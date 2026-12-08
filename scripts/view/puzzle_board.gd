class_name PuzzleBoard
extends Node3D
## Vista del puzzle: coloca objetos, traduce toques y anima. No decide reglas.

const PICK_RADIUS: float = 66.0
const BIN_PICK_RADIUS: float = 90.0
const BIN_X: Array[float] = [-2.34, -0.78, 0.78, 2.34]
const BELT_X: Array[float] = [-1.55, -0.25, 1.05, 2.35]

signal selection_changed(item: int)

var state: PuzzleState
var stage: FactoryStage
var selected: int = -1
var item_nodes: Dictionary = {}
var bin_nodes: Array[Node3D] = []
var _ring: MeshInstance3D
var _bounce: Tween


func setup(puzzle: PuzzleState, factory: FactoryStage) -> void:
	state = puzzle
	stage = factory
	for i: int in state.level.bins.size():
		var data: Dictionary = state.level.bins[i]
		var bin: Node3D = Toy.spawn("bin_" + str(data["accepts"]), self, Vector3(BIN_X[i], 0, FactoryStage.BIN_Z))
		Toy.spawn("symbol_" + str(data["symbol"]), bin, Vector3(0, 0.52, 0.59), 1.25)
		bin_nodes.append(bin)
	for slot: int in state.shelf_items.size():
		_spawn_item(state.shelf_items[slot], _shelf_position(slot))
	_arrange_belt(false)
	_build_ring()
	state.sorted.connect(_on_sorted)
	state.rejected.connect(_on_rejected)
	state.belt_changed.connect(_arrange_belt.bind(true))


## Punto de pantalla donde se puede tocar un objeto (lo usan también las pruebas).
func item_screen_position(item: int) -> Vector2:
	var node: Node3D = item_nodes[item]
	var home: Vector3 = node.get_meta("home")
	return stage.camera.unproject_position(home + Vector3(0, 0.33, 0))


func bin_screen_position(bin: int) -> Vector2:
	return stage.camera.unproject_position(bin_nodes[bin].global_position + Vector3(0, 0.7, 0.2))


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if state == null or touch == null or not touch.pressed or touch.index != 0:
		return
	tap(touch.position)


func tap(point: Vector2) -> void:
	if state.status != PuzzleState.Status.PLAYING:
		return
	var item: int = -1
	var best: float = PICK_RADIUS
	for id: int in item_nodes:
		if state.can_select(id):
			var distance: float = point.distance_to(item_screen_position(id))
			if distance < best:
				best = distance
				item = id
	if item >= 0:
		_select(-1 if item == selected else item)
		return
	if selected < 0:
		return
	var bin: int = -1
	best = BIN_PICK_RADIUS
	for i: int in bin_nodes.size():
		var distance: float = point.distance_to(bin_screen_position(i))
		if distance < best:
			best = distance
			bin = i
	if bin >= 0:
		state.try_sort(selected, bin)


func _select(item: int) -> void:
	if _bounce != null:
		_bounce.kill()
		_bounce = null
	if selected >= 0 and item_nodes.has(selected):
		var old: Node3D = item_nodes[selected]
		old.position = old.get_meta("home")
		old.scale = Vector3.ONE
	selected = item
	_ring.visible = item >= 0
	if item >= 0:
		var node: Node3D = item_nodes[item]
		var home: Vector3 = node.get_meta("home")
		_ring.position = home + Vector3(0, 0.03, 0)
		node.scale = Vector3.ONE * 1.18
		_bounce = node.create_tween().set_loops()
		_bounce.tween_property(node, "position", home + Vector3(0, 0.32, 0), 0.28).set_trans(Tween.TRANS_SINE)
		_bounce.tween_property(node, "position", home + Vector3(0, 0.16, 0), 0.28).set_trans(Tween.TRANS_SINE)
	selection_changed.emit(item)


func _on_sorted(item: int, bin: int) -> void:
	_select(-1)
	var node: Node3D = item_nodes[item]
	item_nodes.erase(item)
	var start: Vector3 = node.position
	var end: Vector3 = bin_nodes[bin].position + Vector3(0, 0.25, 0)
	var tween: Tween = node.create_tween()
	tween.tween_method(func(t: float) -> void:
		node.position = start.lerp(end, t) + Vector3(0, sin(t * PI) * 2.0, 0)
		node.rotation.y = t * TAU
	, 0.0, 1.0, 0.5)
	tween.tween_property(node, "scale", Vector3.ONE * 0.2, 0.12)
	tween.tween_callback(func() -> void:
		_squash(bin_nodes[bin])
		_burst(end + Vector3(0, 0.9, 0), Color("fff26b"))
		stage.cheer()
		node.queue_free())


func _on_rejected(item: int, bin: int) -> void:
	_select(-1)
	var node: Node3D = item_nodes[item]
	var home: Vector3 = node.get_meta("home")
	var above: Vector3 = bin_nodes[bin].position + Vector3(0, 1.5, 0)
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "position", above, 0.28).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		_burst(above, Color("ff4b55"))
		_shake(bin_nodes[bin])
		Input.vibrate_handheld(60))
	tween.tween_property(node, "position", home, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _squash(node: Node3D) -> void:
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "scale", Vector3(1.14, 0.84, 1.14), 0.08)
	tween.tween_property(node, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _shake(node: Node3D) -> void:
	var x: float = BIN_X[bin_nodes.find(node)]
	var tween: Tween = node.create_tween()
	for offset: float in [0.14, -0.12, 0.08, -0.05, 0.0]:
		tween.tween_property(node, "position:x", x + offset, 0.05)


func _burst(at: Vector3, color: Color) -> void:
	var particles := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	mesh.radial_segments = 6
	mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	particles.mesh = mesh
	particles.amount = 14
	particles.lifetime = 0.55
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = Vector3.UP
	particles.spread = 70.0
	particles.initial_velocity_min = 2.0
	particles.initial_velocity_max = 3.8
	particles.position = at
	add_child(particles)
	particles.emitting = true
	get_tree().create_timer(1.0).timeout.connect(particles.queue_free)


func _spawn_item(item: int, at: Vector3) -> Node3D:
	var product: Dictionary = state.level.catalog[state.items[item]]
	var node: Node3D = Toy.spawn(str(product["model"]), self, at)
	node.set_meta("home", at)
	item_nodes[item] = node
	return node


func _shelf_position(slot: int) -> Vector3:
	var x: float = -2.1 + 1.4 * (slot % 4)
	if slot < 4:
		return Vector3(x, 1.25, FactoryStage.SHELF_Z - 0.45)
	return Vector3(x, 0.45, FactoryStage.SHELF_Z + 0.5)


## El primero de la cola está a la derecha; los nuevos salen de la máquina.
func _arrange_belt(animated: bool) -> void:
	var visible_items: Array[int] = state.visible_belt()
	for slot: int in visible_items.size():
		var item: int = visible_items[slot]
		var target := Vector3(BELT_X[BELT_X.size() - 1 - slot], FactoryStage.BELT_Y, FactoryStage.BELT_Z)
		if not item_nodes.has(item):
			_spawn_item(item, Vector3(-3.4, FactoryStage.BELT_Y, FactoryStage.BELT_Z) if animated else target)
		var node: Node3D = item_nodes[item]
		node.set_meta("home", target)
		if animated:
			node.create_tween().tween_property(node, "position", target, 0.45).set_trans(Tween.TRANS_QUAD)
	if animated:
		stage.push_belt()


func _build_ring() -> void:
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.44
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("fff26b")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	torus.material = material
	_ring.mesh = torus
	_ring.visible = false
	add_child(_ring)
