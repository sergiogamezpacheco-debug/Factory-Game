class_name Molds
extends RefCounted
## Moldes con la silueta de lo que se fabrica: caramelo envuelto, osito, piruleta con palo, chicle…
## Las siluetas están tumbadas (x, z), con la cabeza hacia -z, y caben en un hueco de 0,56 × 0,84.

static var _cache: Dictionary = {}


static func _oval(c: Vector2, r: Vector2, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i: int in n:
		out.append(c + Vector2(cos(TAU * i / n) * r.x, sin(TAU * i / n) * r.y))
	return out


static func _box(c: Vector2, s: Vector2, r: float = 0.06) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: int in 4:
		var q := Vector2([1, -1, -1, 1][k], [1, 1, -1, -1][k])
		for i: int in 4:
			out.append(c + q * (s / 2.0 - Vector2(r, r)) + Vector2.from_angle(PI / 2.0 * (k + i / 3.0)) * r)
	return out


static func _join(parts: Array[PackedVector2Array]) -> PackedVector2Array:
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
			p = _join([_oval(Vector2.ZERO, Vector2(0.23, 0.25)),
				PackedVector2Array([Vector2(-0.05, -0.18), Vector2(0.05, -0.18), Vector2(0.19, -0.41), Vector2(0, -0.36), Vector2(-0.19, -0.41)]),
				PackedVector2Array([Vector2(0.05, 0.18), Vector2(-0.05, 0.18), Vector2(-0.19, 0.41), Vector2(0, 0.36), Vector2(0.19, 0.41)])])
		"golosinas1", "jugueteria1":
			p = _join([_oval(Vector2(0, 0.1), Vector2(0.18, 0.2)), _oval(Vector2(0, -0.19), Vector2(0.17, 0.155)),
				_oval(Vector2(-0.135, -0.32), Vector2(0.075, 0.075), 12), _oval(Vector2(0.135, -0.32), Vector2(0.075, 0.075), 12),
				_oval(Vector2(-0.2, 0.03), Vector2(0.075, 0.1), 12), _oval(Vector2(0.2, 0.03), Vector2(0.075, 0.1), 12),
				_oval(Vector2(-0.12, 0.3), Vector2(0.09, 0.11), 12), _oval(Vector2(0.12, 0.3), Vector2(0.09, 0.11), 12)])
		"golosinas2":
			p = _join([_oval(Vector2(0, -0.14), Vector2(0.27, 0.27), 24), _box(Vector2(0, 0.25), Vector2(0.09, 0.34), 0.02)])
		"golosinas3":
			p = _box(Vector2.ZERO, Vector2(0.34, 0.68), 0.07)
		"jugueteria0":
			p = _oval(Vector2.ZERO, Vector2(0.28, 0.28), 24)
		"jugueteria2":
			p = _join([_box(Vector2(0, 0.17), Vector2(0.56, 0.28), 0.03), _box(Vector2(0, -0.1), Vector2(0.28, 0.32), 0.03), _box(Vector2(0, -0.29), Vector2(0.12, 0.1), 0.02)])
		"jugueteria3":
			p = _join([_box(Vector2.ZERO, Vector2(0.62, 0.3), 0.08), _box(Vector2(-0.18, 0), Vector2(0.13, 0.4), 0.03), _box(Vector2(0.18, 0), Vector2(0.13, 0.4), 0.03)])
		"golosinas4":
			p = _box(Vector2.ZERO, Vector2(0.44, 0.74), 0.05)
		"golosinas5":
			p = _join([_oval(Vector2(0, -0.08), Vector2(0.27, 0.27), 28), _box(Vector2(0.21, 0.17), Vector2(0.12, 0.48), 0.05)])
		"golosinas6":
			p = _box(Vector2.ZERO, Vector2(0.5, 0.5), 0.14)
		"golosinas7":
			for i: int in 32:
				var a: float = TAU * i / 32.0
				p.append(Vector2(cos(a) * 0.27 * (1.0 + 0.16 * sin(a)), sin(a) * 0.36))
		"jugueteria4":
			p = _join([_oval(Vector2(0, -0.25), Vector2(0.16, 0.16)), PackedVector2Array([Vector2(-0.08, -0.12), Vector2(0.08, -0.12), Vector2(0.25, 0.24), Vector2(-0.25, 0.24)]),
				_box(Vector2(0, -0.02), Vector2(0.48, 0.1), 0.04), _box(Vector2(-0.09, 0.3), Vector2(0.11, 0.24), 0.04), _box(Vector2(0.09, 0.3), Vector2(0.11, 0.24), 0.04)])
		"jugueteria5":
			p = _join([_box(Vector2(0, 0.05), Vector2(0.46, 0.46), 0.03), _oval(Vector2(0, -0.24), Vector2(0.1, 0.1))])
			p = Geometry2D.clip_polygons(p, _oval(Vector2(0, 0.24), Vector2(0.09, 0.09)))[0]
		"jugueteria6":
			p = _join([_box(Vector2(0, 0.0), Vector2(0.15, 0.8), 0.07), _box(Vector2(0, -0.08), Vector2(0.62, 0.17), 0.06), _box(Vector2(0, 0.32), Vector2(0.32, 0.11), 0.04)])
		"jugueteria7":
			p = _join([_oval(Vector2(0, -0.22), Vector2(0.15, 0.15)), PackedVector2Array([Vector2(-0.07, -0.12), Vector2(0.07, -0.12), Vector2(0.2, 0.26), Vector2(-0.2, 0.26)]), _box(Vector2(0, 0.31), Vector2(0.5, 0.14), 0.05)])
		"alimentacion0", "alimentacion1", "alimentacion2", "alimentacion3":
			p = _join([_box(Vector2(0, 0.1), Vector2(0.52, 0.64), 0.09), _box(Vector2(0, -0.27), Vector2(0.2, 0.3), 0.04)])
		"alimentacion4":
			p = _join([PackedVector2Array([Vector2(-0.29, -0.24), Vector2(0.29, -0.24), Vector2(0.23, 0.42), Vector2(-0.23, 0.42)]), _box(Vector2(0, -0.26), Vector2(0.62, 0.08), 0.03), _box(Vector2(0.09, -0.36), Vector2(0.06, 0.2), 0.02)])
		"alimentacion5":
			p = _box(Vector2(0, 0.05), Vector2(0.56, 0.7), 0.05)
		"alimentacion6":
			p = _join([PackedVector2Array([Vector2(-0.29, -0.16), Vector2(0.29, -0.16), Vector2(0.24, 0.4), Vector2(-0.24, 0.4)]), _oval(Vector2(-0.12, -0.2), Vector2(0.16, 0.16)), _oval(Vector2(0.12, -0.2), Vector2(0.16, 0.16)), _oval(Vector2(0, -0.29), Vector2(0.15, 0.13))])
		"alimentacion7":
			p = _join([PackedVector2Array([Vector2(-0.29, -0.22), Vector2(0.29, -0.22), Vector2(0.24, 0.38), Vector2(-0.24, 0.38)]), _box(Vector2(0, -0.24), Vector2(0.64, 0.09), 0.03)])
		_:
			p = _oval(Vector2.ZERO, Vector2(0.24, 0.3))
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	_cache[key] = p
	return p


static func scaled(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO) * pts


static func grown(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	return Geometry2D.offset_polygon(pts, d, Geometry2D.JOIN_ROUND)[0]


## Pieza maciza con esa planta (también con entrantes). Su base queda en `pos`.
static func prism(parent: Node, pts: PackedVector2Array, h: float, pos: Vector3, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i: int in Geometry2D.triangulate_polygon(pts):
		st.add_vertex(Vector3(pts[i].x, h, pts[i].y))
	for i: int in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		var n := Vector3(b.y - a.y, 0, a.x - b.x).normalized()
		for v: Vector3 in [Vector3(a.x, 0, a.y), Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), Vector3(a.x, 0, a.y), Vector3(b.x, h, b.y), Vector3(b.x, 0, b.y)]:
			st.set_normal(n)
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.35
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	parent.add_child(mi)
	return mi


## Solo la cara de arriba, con la textura repartida sobre un rectángulo `span` centrado en la pieza.
static func face(pts: PackedVector2Array, span: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i: int in Geometry2D.triangulate_polygon(pts):
		st.set_uv(pts[i] / span + Vector2(0.5, 0.5))
		st.add_vertex(Vector3(pts[i].x, 0, pts[i].y))
	return st.commit()


## Hueco vacío: borde claro y fondo oscuro. Devuelve el fondo (cambia de color al pasar bajo la boquilla).
static func well(parent: Node, pts: PackedVector2Array, pos: Vector3) -> MeshInstance3D:
	prism(parent, grown(pts, 0.035), 0.012, pos, Color("f6f8fc"))
	return prism(parent, pts, 0.018, pos, Color("4a3a5e"))


## Bandeja decorativa de 6 huecos ya llenos.
static func tray(parent: Node, type: String, kind: int, pos: Vector3, k: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.scale = Vector3.ONE * k
	Kit.box3(n, Vector3(4.6, 0.1, 1.1), Vector3(0, 0.05, 0), Color("dfe6f0"))
	var pr: Dictionary = Catalog.product(kind, type)
	for i: int in 6:
		var at := Vector3((i - 2.5) * 0.7, 0.1, 0)
		well(n, shape(type, kind), at)
		prism(n, grown(shape(type, kind), -0.02), 0.12, at, Color(str(pr.get("liquid", pr["color"]))))
	return n


## Cuerpo de revolución entre dos alturas de un perfil [altura, radio]: botellas y el líquido de dentro.
static func lathe(profile: Array, y0: float, y1: float, grow: float) -> ArrayMesh:
	var ring: Array[Vector2] = [Vector2(_radius(profile, y0) + grow, y0)]
	for p: Array in profile:
		if float(p[0]) > y0 + 0.001 and float(p[0]) < y1 - 0.001:
			ring.append(Vector2(float(p[1]) + grow, float(p[0])))
	ring.append(Vector2(_radius(profile, y1) + grow, y1))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg: int = 20
	for i: int in seg:
		var a := Vector3(cos(TAU * i / seg), 0, sin(TAU * i / seg))
		var b := Vector3(cos(TAU * (i + 1) / seg), 0, sin(TAU * (i + 1) / seg))
		for k: int in ring.size() - 1:
			var lo: Vector2 = ring[k]
			var hi: Vector2 = ring[k + 1]
			var ny: float = (lo.x - hi.x) / maxf(hi.y - lo.y, 0.001)
			for v: Array in [[a, lo], [b, hi], [a, hi], [a, lo], [b, lo], [b, hi]]:
				st.set_normal(((v[0] as Vector3) + Vector3(0, ny, 0)).normalized())
				st.add_vertex((v[0] as Vector3) * (v[1] as Vector2).x + Vector3(0, (v[1] as Vector2).y, 0))
		for v: Vector3 in [Vector3.ZERO, b, a]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v * ring[-1].x + Vector3(0, y1, 0))
	return st.commit()


static func _radius(profile: Array, y: float) -> float:
	for i: int in range(1, profile.size()):
		if y <= float(profile[i][0]):
			return lerpf(float(profile[i - 1][1]), float(profile[i][1]), clampf(inverse_lerp(float(profile[i - 1][0]), float(profile[i][0]), y), 0.0, 1.0))
	return float(profile[-1][1])
