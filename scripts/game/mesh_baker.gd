class_name MeshBaker
extends RefCounted
## Fusiona un escenario estático en pocas mallas (por trozos, con colores de vértice) para que el
## móvil dibuje el mapa con muy pocas llamadas. Lo transparente, sin sombreado, las etiquetas y los
## MultiMesh se conservan como nodos aparte (con sus grupos).

const CHUNK: float = 32.0


## Malla única (colores de vértice) de un modelo .glb instanciado, en su espacio local.
static func model_mesh(src: Node3D) -> ArrayMesh:
	var acc: Dictionary = {}
	_collect(src, Transform3D.IDENTITY, acc, true, src)
	return _to_mesh(acc.get(Vector2i.ZERO, {}))


static func bake(src: Node3D) -> Node3D:
	var out := Node3D.new()
	out.name = "BakedScenery"
	var acc: Dictionary = {}
	var keep: Array[Node] = []
	_walk(src, Transform3D.IDENTITY, acc, keep)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	var i: int = 0
	for k: Vector2i in acc:
		var mi := MeshInstance3D.new()
		mi.name = "Chunk_%d" % i
		mi.mesh = _to_mesh(acc[k])
		mi.material_override = mat
		out.add_child(mi)
		i += 1
	for node: Node in keep:
		var xf: Transform3D = node.get_meta("_xf", Transform3D.IDENTITY)
		node.remove_meta("_xf")
		node.get_parent().remove_child(node)
		out.add_child(node)
		if node is Node3D:
			(node as Node3D).transform = xf
	return out


static func _walk(node: Node, parent_xf: Transform3D, acc: Dictionary, keep: Array[Node]) -> void:
	var xf: Transform3D = parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	if node is Label3D or node is MultiMeshInstance3D or node is GPUParticles3D or node is CPUParticles3D:
		(node as Node3D).set_meta("_xf", xf)
		keep.append(node)
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var special: bool = false
		for s: int in mi.mesh.get_surface_count() if mi.mesh != null else 0:
			var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(s)
			if m is StandardMaterial3D:
				var sm := m as StandardMaterial3D
				special = special or sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.emission_enabled
		if special or not mi.visible:
			mi.set_meta("_xf", xf)
			keep.append(mi)
			return
		_add_mesh(mi, xf, acc)
	for c: Node in node.get_children():
		_walk(c, xf, acc, keep)


static func _collect(node: Node, xf0: Transform3D, acc: Dictionary, single: bool, top: Node) -> void:
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = Transform3D.IDENTITY
		var p: Node = mi
		while p != top and p != null:
			if p is Node3D:
				xf = (p as Node3D).transform * xf
			p = p.get_parent()
		_add_mesh(mi as MeshInstance3D, xf, acc, single)


static func _add_mesh(mi: MeshInstance3D, xf: Transform3D, acc: Dictionary, single: bool = false) -> void:
	if mi.mesh == null:
		return
	var key := Vector2i.ZERO
	if not single:
		var o: Vector3 = xf.origin
		key = Vector2i(floori(o.x / CHUNK), floori(o.z / CHUNK))
	if not acc.has(key):
		acc[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray()}
	var a: Dictionary = acc[key]
	var basis_n: Basis = xf.basis.inverse().transposed()
	for s: int in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var m: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(s)
		var albedo := Color.WHITE
		var use_vc: bool = false
		if m is StandardMaterial3D:
			albedo = (m as StandardMaterial3D).albedo_color
			use_vc = (m as StandardMaterial3D).vertex_color_use_as_albedo
		var order: PackedInt32Array = idx
		if order.is_empty():
			order.resize(verts.size())
			for i: int in verts.size():
				order[i] = i
		var vv: PackedVector3Array = a["v"]
		var nn: PackedVector3Array = a["n"]
		var cc: PackedColorArray = a["c"]
		for i: int in order:
			vv.append(xf * verts[i])
			nn.append((basis_n * (norms[i] if i < norms.size() else Vector3.UP)).normalized())
			# Mismo aspecto que sin hornear: colores de vértice de los .glb tal cual y albedo sin convertir
			if i < cols.size():
				cc.append(cols[i] * (albedo if use_vc else Color.WHITE))
			else:
				cc.append(albedo)
		a["v"] = vv
		a["n"] = nn
		a["c"] = cc


static func _to_mesh(a: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if a.is_empty() or (a["v"] as PackedVector3Array).is_empty():
		return mesh
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a["v"]
	arr[Mesh.ARRAY_NORMAL] = a["n"]
	arr[Mesh.ARRAY_COLOR] = a["c"]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh
