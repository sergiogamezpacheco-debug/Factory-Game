class_name DockingSim
extends RefCounted
## Atraque: el barco avanza hacia el muelle empujado por una corriente lateral variable.
## Se gobierna a babor y estribor, se frena con la máquina y hay que tocar el muelle despacio
## dentro del atraque marcado. Después se lanzan dos amarras en el momento justo.

const HALF_W: float = 4.6
const SAFE: float = 1.1
const BERTH_TOL: float = 0.9
const START_Z: float = 34.0
const ROPE_PERFECT: float = 0.14
const ROPE_GOOD: float = 0.3

var boat_half: float = 0.7
var x: float = 0.0
var vx: float = 0.0
var z: float = START_Z
var vz: float = 3.0
var cruise: float = 3.0
var berth_x: float = 0.0
var t: float = 0.0
var current: float = 0.0
var bumps: int = 0
var docked: bool = false
var hit: bool = false
var contact_speed: float = 0.0
var offset: float = 0.0
var ropes: Array[String] = []
## Multiplicador de tiempo (solo para pruebas automáticas en equipos lentos).
var speed: float = 1.0
var _ph: float = 0.0
var _strength: float = 0.9
var rng := RandomNumberGenerator.new()


func _init(seed_value: int, half_width_of_boat: float = 0.7, strength: float = 0.9) -> void:
	rng.seed = seed_value
	boat_half = half_width_of_boat
	_strength = strength
	berth_x = rng.randf_range(-2.0, 2.0)
	x = rng.randf_range(-2.4, 2.4)
	_ph = rng.randf() * TAU


func current_at(time: float) -> float:
	return _strength * sin(time * 0.33 + _ph) + 0.3 * sin(time * 1.25 + _ph * 2.0)


## steer: -1 babor (izquierda), 1 estribor. Devuelve "banda", "contacto" o "".
func step(dt: float, steer: float, brake: bool) -> String:
	if docked:
		return ""
	dt *= speed
	t += dt
	current = current_at(t)
	vx += (clampf(steer, -1.0, 1.0) * 2.8 + current) * dt
	vx *= pow(0.3, dt)
	x += vx * dt
	var ev: String = ""
	var lim: float = HALF_W - boat_half
	if absf(x) > lim:
		x = signf(x) * lim
		if absf(vx) > 0.5:
			bumps += 1
			ev = "banda"
		vx = -vx * 0.3
	if brake:
		vz = maxf(0.0, vz - 2.0 * dt)
	else:
		if z > 9.0:
			vz = move_toward(vz, cruise, 0.8 * dt)
		vz = maxf(vz, 0.4)
	z -= vz * dt
	if z <= 0.0:
		z = 0.0
		docked = true
		contact_speed = vz
		hit = vz > SAFE
		offset = absf(x - berth_x)
		vz = 0.0
		return "contacto"
	return ev


func in_berth() -> bool:
	return offset <= BERTH_TOL


## Posición del lazo de la amarra a lo largo del muelle (oscila sobre el bolardo).
func rope_offset(time: float) -> float:
	return sin(time * (3.0 + ropes.size() * 0.6)) * 1.0


func throw_rope(off: float) -> String:
	var r: String = "perfecto" if absf(off) <= ROPE_PERFECT else ("bien" if absf(off) <= ROPE_GOOD else "fallida")
	ropes.append(r)
	return r


func done() -> bool:
	return docked and ropes.size() >= 2


func stars() -> int:
	var pts: float = 3.0
	if hit:
		pts -= 1.0
	if not in_berth():
		pts -= 1.0
	if bumps >= 2:
		pts -= 1.0
	for r: String in ropes:
		if r == "fallida":
			pts -= 0.5
	return clampi(int(floor(pts)), 1, 3)
