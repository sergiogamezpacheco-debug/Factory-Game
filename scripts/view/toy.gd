class_name Toy
extends RefCounted
## Instancia modelos GLB aplicando el material compartido.

static var _material: StandardMaterial3D


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = false
		_material.roughness = 0.6
		_material.metallic_specular = 0.35
	return _material


static func spawn(model: String, parent: Node3D, at: Vector3 = Vector3.ZERO, size: float = 1.0) -> Node3D:
	var path: String = model if model.begins_with("res://") else "res://assets/models/%s.glb" % model
	var node: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_override = material()
	parent.add_child(node)
	node.position = at
	node.scale = Vector3.ONE * size
	return node
