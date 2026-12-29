class_name FaceFix
extends RefCounted
## Quita el parpadeo de las paredes: cuando dos cajas de distinto color comparten el mismo plano, el
## móvil duda cuál pintar. La cara más pequeña se adelanta un par de centímetros sobre la grande.

const NEAR: float = 0.012
const STEP: float = 0.018


static func fix(root: Node3D, skip: Node = null) -> int:
	var boxes: Array = []
	_walk(root, Transform3D.IDENTITY, boxes, skip)
	var grow: Dictionary = {}
	for ax: int in 3:
		var u: int = (ax + 1) % 3
		var v: int = (ax + 2) % 3
		for sd: int in 2:
			if ax == 1 and sd == 0:
				continue  # La cara de abajo no se ve nunca
			var faces: Array = []
			for i: int in boxes.size():
				var bb: AABB = boxes[i][0]
				faces.append([bb.end[ax] if sd == 1 else bb.position[ax], i])
			faces.sort()
			var from: int = 0
			while from < faces.size():
				var to: int = from + 1
				while to < faces.size() and float(faces[to][0]) - float(faces[to - 1][0]) <= NEAR:
					to += 1
				if to - from > 1:
					_cluster(boxes, faces.slice(from, to), ax, u, v, sd, grow)
				from = to
	for i: int in grow:
		_apply(boxes[i], grow[i])
	return grow.size()


## De la cara más grande a la más pequeña: cada una se pone por delante de las que pisa.
static func _cluster(boxes: Array, faces: Array, ax: int, u: int, v: int, sd: int, grow: Dictionary) -> void:
	var list: Array = []
	for f: Array in faces:
		var bb: AABB = boxes[int(f[1])][0]
		list.append([-bb.size[u] * bb.size[v], int(f[1]), float(f[0])])
	list.sort()
	var out: float = 1.0 if sd == 1 else -1.0
	var done: Array = []
	for e: Array in list:
		var a: AABB = boxes[int(e[1])][0]
		var ca: Color = boxes[int(e[1])][1]
		var at: float = float(e[2]) * out
		var want: float = at
		for d: Array in done:
			if absf(want - float(d[1])) > NEAR and want > float(d[1]):
				continue
			if ca.is_equal_approx(boxes[int(d[0])][1]):
				continue
			var b: AABB = boxes[int(d[0])][0]
			if minf(a.end[u], b.end[u]) - maxf(a.position[u], b.position[u]) > 0.02 and minf(a.end[v], b.end[v]) - maxf(a.position[v], b.position[v]) > 0.02:
				want = maxf(want, float(d[1]) + STEP)
		done.append([int(e[1]), want])
		if want > at + 0.0001:
			if not grow.has(int(e[1])):
				grow[int(e[1])] = []
			(grow[int(e[1])] as Array).append([ax, sd, want - at])


static func _apply(b: Array, list: Array) -> void:
	var mi: MeshInstance3D = b[2]
	var xf: Transform3D = b[3]
	var bm: BoxMesh = mi.mesh
	var size: Vector3 = bm.size
	for g: Array in list:
		var dir := Vector3.ZERO
		dir[int(g[0])] = 1.0 if int(g[1]) == 1 else -1.0
		for k: int in 3:
			var col: Vector3 = xf.basis[k]
			if absf(col.normalized().dot(dir)) > 0.99:
				size[k] += float(g[2]) / col.length()
				mi.position += mi.transform.basis[k].normalized() * signf(col.dot(dir)) * float(g[2]) / col.length() * mi.transform.basis[k].length() / 2.0
	bm.size = size


static func _walk(n: Node, xf: Transform3D, out: Array, skip: Node) -> void:
	for c: Node in n.get_children():
		if c == skip:
			continue
		var x2: Transform3D = xf
		if c is Node3D:
			if not (c as Node3D).visible:
				continue
			x2 = xf * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is BoxMesh:
			var ok: bool = true
			for k: int in 3:
				var m: Vector3 = x2.basis[k].normalized().abs()
				ok = ok and maxf(m.x, maxf(m.y, m.z)) > 0.9999
			if ok:
				var mt: Material = (c as MeshInstance3D).material_override
				if mt == null:
					mt = (c as MeshInstance3D).mesh.surface_get_material(0)
				var see: bool = not (mt is BaseMaterial3D and (mt as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED)
				if see:
					out.append([x2 * (c as MeshInstance3D).get_aabb(), (mt as BaseMaterial3D).albedo_color if mt is BaseMaterial3D else Color.BLACK, c, x2])
		_walk(c, x2, out, skip)
