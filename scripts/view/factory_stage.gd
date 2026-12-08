class_name FactoryStage
extends Node3D
## Decorado, luz y cámara de la zona de clasificación inicial.

const BELT_Z: float = -2.6
const BELT_Y: float = 0.65
const SHELF_Z: float = -0.4
const BIN_Z: float = 2.7
## Ancho de mundo que siempre debe verse, sea cual sea la pantalla.
const CAMERA_FOV: float = 34.0

var camera: Camera3D
var _slats: Array[Node3D] = []
var _belt_offset: float = 0.0
var _belt_boost: float = 0.0
var _worker: Node3D


func _ready() -> void:
	_build_light()
	_build_camera()
	Toy.spawn("floor", self)
	Toy.spawn("wall", self, Vector3(0, 0, -5.2))
	Toy.spawn("conveyor", self, Vector3(0, 0, BELT_Z))
	for i: int in 18:
		_slats.append(Toy.spawn("slat", self, Vector3(0, BELT_Y - 0.03, BELT_Z)))
	Toy.spawn("machine", self, Vector3(-3.55, 0, BELT_Z), 0.9)
	Toy.spawn("shelf", self, Vector3(0, 0, SHELF_Z))
	Toy.spawn("hazard", self, Vector3(0, 0, 1.45))
	Toy.spawn("hazard", self, Vector3(0, 0, 3.8))
	_worker = Toy.spawn("worker", self, Vector3(0.0, 0, 5.1), 1.05)
	_worker.rotation.y = -0.15
	for spot: Vector3 in [Vector3(-3.0, 0, 4.9), Vector3(-2.2, 0, 5.5), Vector3(3.1, 0, 5.2)]:
		Toy.spawn("crate", self, spot).rotation.y = spot.x * 0.2
	Toy.spawn("crate", self, Vector3(-2.9, 0.68, 4.95), 0.8).rotation.y = 0.5
	Toy.spawn("crate", self, Vector3(3.0, 0, -4.2))
	for spot: Vector3 in [Vector3(-3.6, 0, 6.6), Vector3(3.7, 0, 6.2), Vector3(3.8, 0, 1.3), Vector3(-3.8, 0, 1.2)]:
		Toy.spawn("tree", self, spot, 0.8)
	_place_slats()


func _process(delta: float) -> void:
	_belt_offset += delta * (0.12 + _belt_boost)
	_belt_boost = move_toward(_belt_boost, 0.0, delta * 3.0)
	_place_slats()


func push_belt() -> void:
	_belt_boost = 1.6


func cheer() -> void:
	var tween: Tween = _worker.create_tween()
	tween.tween_property(_worker, "position:y", 0.45, 0.16).set_ease(Tween.EASE_OUT)
	tween.tween_property(_worker, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)


func _place_slats() -> void:
	for i: int in _slats.size():
		_slats[i].position.x = -3.6 + fposmod(i * 0.4 + _belt_offset, 7.2)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = CAMERA_FOV
	add_child(camera)
	var target := Vector3(0, 0.4, 0.1)
	var pitch: float = deg_to_rad(47.0)
	camera.position = target + Vector3(0, sin(pitch), cos(pitch)) * 13.2
	camera.look_at(target)
	camera.current = true


func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_color = Color("fff3dc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 28.0
	add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8fd3ff")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cdd9ff")
	env.ambient_light_energy = 0.65
	world.environment = env
	add_child(world)
