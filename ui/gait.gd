class_name Gait
extends Node
## Hace andar a una persona: mide cuánto se desplaza su modelo y mueve piernas y brazos a ese paso.
## Vale para cualquier forma de moverla (cálculo propio o tween). Parada, solo respira.

## Longitud de una zancada completa (dos pasos), en medidas del modelo.
const STRIDE: float = 1.05

var body: Node3D
var mat: ShaderMaterial
var _last: Vector3
var _phase: float = 0.0
var _walk: float = 0.0
var _new: bool = true


static func is_folk(model: String) -> bool:
	return model == "dog" or model.begins_with("person_") or model.begins_with("worker_") or model.begins_with("c_") or model.begins_with("barista")


static func add(node: Node3D, model: String, glow: bool) -> void:
	var g := Gait.new()
	g.name = "Gait"
	g.body = node
	g.mat = ShaderMaterial.new()
	g.mat.shader = preload("res://assets/shaders/folk.gdshader")
	g.mat.set_shader_parameter("seed", randf() * TAU)
	g.mat.set_shader_parameter("dog", model == "dog")
	g.mat.set_shader_parameter("glow", 1.0 if glow else 0.0)
	if model.begins_with("worker_carry"):
		g.mat.set_shader_parameter("arms", 0.0)
	if model.begins_with("worker_work") or model.begins_with("worker_talk") or model.begins_with("barista"):
		g.mat.set_shader_parameter("work", 1.0)
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = g.mat
	node.add_child(g)


func _process(delta: float) -> void:
	if not body.is_visible_in_tree():
		_new = true
		return
	var p: Vector3 = body.global_position
	if _new:
		_new = false
		_last = p
		return
	var d := Vector2(p.x - _last.x, p.z - _last.z).length() / maxf(0.05, body.global_transform.basis.get_scale().x)
	_last = p
	# Un salto grande es que lo han recolocado, no que ande
	var moving: bool = d > 0.0005 and d < 1.5
	if not moving and _walk <= 0.0:
		return
	_walk = move_toward(_walk, 1.0 if moving else 0.0, delta * 7.0)
	if moving:
		_phase = fmod(_phase + d / STRIDE * TAU, TAU)
	mat.set_shader_parameter("phase", _phase)
	mat.set_shader_parameter("walk", _walk)
