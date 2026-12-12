class_name Build
extends RefCounted
## Piezas de escenario reutilizables (suelos, muros, edificios, nave interior).


static func slab(parent: Node, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	return Kit.box3(parent, size, pos + Vector3(0, size.y / 2.0, 0), color)


static func wall(parent: Node, a: Vector2, b: Vector2, h: float = 1.3, color: Color = Color("f4e6cc"), cap: Color = Color("f39b3d")) -> void:
	var d: Vector2 = b - a
	var n := Node3D.new()
	parent.add_child(n)
	n.position = Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0)
	n.rotation.y = -atan2(d.y, d.x)
	Kit.box3(n, Vector3(d.length() + 0.4, h, 0.4), Vector3(0, h / 2.0, 0), color)
	Kit.box3(n, Vector3(d.length() + 0.5, 0.18, 0.5), Vector3(0, h + 0.09, 0), cap)


static func ortho_camera(parent: Node, target: Vector3, size: float, yaw_deg: float, pitch_deg: float, v_offset: float = 0.0) -> Camera3D:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = size
	cam.far = 200.0
	parent.add_child(cam)
	var yaw: float = deg_to_rad(yaw_deg)
	var pitch: float = deg_to_rad(pitch_deg)
	cam.look_at_from_position(target + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * 60.0, target)
	cam.v_offset = v_offset
	cam.current = true
	return cam


## Fábrica de alimentación vista desde el mapa.
static func food_building(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	slab(n, Vector3(7.6, 0.14, 6.6), Vector3.ZERO, Color("c3c9d4"))
	slab(n, Vector3(5.0, 2.2, 3.4), Vector3(-0.8, 0.14, -0.9), Color("f6ead2"))
	slab(n, Vector3(5.2, 0.2, 3.6), Vector3(-0.8, 2.34, -0.9), Color("f39b3d"))
	for i: int in 3:
		var roof := Kit.box3(n, Vector3(1.7, 0.35, 3.5), Vector3(-2.5 + i * 1.7, 2.75, -0.9), Color("e8494f"))
		roof.rotation.z = 0.32
	slab(n, Vector3(1.6, 1.4, 0.1), Vector3(-0.8, 0.14, 0.82), Color("4b5468"))
	slab(n, Vector3(0.5, 1.8, 0.5), Vector3(1.0, 2.3, -2.0), Color("9aa3b8"))
	slab(n, Vector3(0.56, 0.25, 0.56), Vector3(1.0, 3.5, -2.0), Color("e8494f"))
	var sign := Kit.label3(n, "ALIMENTACIÓN", Vector3(-0.8, 1.85, 0.86), 54)
	sign.modulate = Color("ffd21f")
	Kit.m3("station_yellow", n, Vector3(2.6, 0.14, 0.9), 0.8, 0.0)
	Kit.m3("conveyor_short", n, Vector3(1.0, 0.14, 1.6), 0.9, 0.0)
	Kit.m3("box", n, Vector3(1.0, 0.85, 1.6), 0.45)
	Kit.m3("pallet_stack", n, Vector3(-2.7, 0.14, 2.0), 0.8, 0.2)
	Kit.m3("truck", n, Vector3(2.0, 0.14, -2.4), 0.5, PI)
	Kit.m3("worker_idle", n, Vector3(-1.2, 0.14, 2.2), 0.9, 0.3)
	return n


## Interior común de los puzles.
static func hall(parent: Node3D, left: String = "red", right: String = "yellow") -> void:
	Kit.world(parent, Color("9fb4d6"), Color("d4dcf0"))
	Kit.m3("floor_tiles", parent)
	Kit.m3("back_wall", parent, Vector3(0, 0, -11))
	Kit.m3("station_" + left, parent, Vector3(-6.3, 0, -6.8), 1.0, 0.35)
	Kit.m3("station_" + right, parent, Vector3(6.3, 0, -6.8), 1.0, -0.35)
	Kit.m3("conveyor", parent, Vector3(-4.0, 0, -6.2), 1.0, -0.2)
	Kit.m3("conveyor", parent, Vector3(4.0, 0, -6.2), 1.0, 0.2)
	Kit.m3("pallet_stack", parent, Vector3(0, 0, -7.6), 1.1, 0.1)
	Kit.m3("arm_yellow", parent, Vector3(-7.4, 0, -9.0), 1.0, 2.6)
	Kit.m3("arm_red", parent, Vector3(7.4, 0, -9.0), 1.0, 0.6)
	Kit.m3("station_" + left, parent, Vector3(-8.2, 0, 0.5), 1.0, 1.4)
	Kit.m3("station_" + right, parent, Vector3(8.2, 0, 0.5), 1.0, -1.4)
	Kit.m3("worker_cheer", parent, Vector3(-5.9, 0, -2.9), 1.15, 0.5)
	Kit.m3("worker_tablet", parent, Vector3(6.0, 0, -2.6), 1.15, -0.5)
	Kit.m3("box", parent, Vector3(-6.4, 0, 6.5), 1.3, 0.5)
	Kit.m3("box", parent, Vector3(6.5, 0, 6.2), 1.3, -0.3)
