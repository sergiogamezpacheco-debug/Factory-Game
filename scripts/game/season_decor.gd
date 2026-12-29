class_name SeasonDecor
extends Node3D
## El polígono según la época real del año: Navidad con nieve, Halloween con calabazas, San Valentín con
## flores, primavera, verano y otoño. También pone gente y perros paseando por las aceras.

var ms: MapWorld
var company: Company
var walkers: Array[Dictionary] = []
var look: String = ""
var rng := RandomNumberGenerator.new()
var _t: float = 0.0
var _sig: String = "-"


func setup(map: MapWorld) -> void:
	ms = map
	company = map.company
	look = season_of(company.now())


## Época del año por fecha real.
static func season_of(unix: float) -> String:
	var forced: String = OS.get_environment("SF_SEASON")
	if forced != "":
		return forced
	var d: Dictionary = Time.get_date_dict_from_unix_time(int(unix))
	var md: int = int(d["month"]) * 100 + int(d["day"])
	if md >= 1201 or md <= 106:
		return "navidad"
	if md <= 131:
		return "invierno"
	if md <= 214:
		return "valentin"
	if md <= 319:
		return "invierno"
	if md <= 614:
		return "primavera"
	if md <= 920:
		return "verano"
	return "halloween" if md >= 1020 and md <= 1102 else "otono"


## Tiempo de hoy: algunos tramos de tres horas llueve (en Navidad nieva).
static func weather(unix: float, lk: String) -> String:
	if lk == "navidad":
		return "nieve"
	var h: int = absi(hash("tiempo%d" % int(unix / 10800.0))) % 100
	if h < int({"invierno": 30, "otono": 28, "primavera": 18, "halloween": 15}.get(lk, 4)) and OS.get_environment("SF_SEASON") == "":
		return "lluvia"
	return str({"valentin": "corazones", "primavera": "petalos", "otono": "hojas", "halloween": "hojas"}.get(lk, ""))


func redraw() -> void:
	var sig: String = look + str(company.decor) + str(Hood.pop(company) / 60)
	for b: Dictionary in company.buildings:
		sig += str(b.get("plot", "")) + str(b["kind"])
	if sig == _sig:
		return
	_sig = sig
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	wish = {}
	walkers.clear()
	rng.seed = 11
	_ground()
	_props()
	_people()


## Hierba libre: ni calles, ni vías, ni parcelas construidas, ni agua.
func _free_cells(n: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var roads: Dictionary = company.road_cells()
	var busy: Array[Rect2i] = []
	for b: Dictionary in company.buildings:
		busy.append(company.brect(b).grow(0))
	for s: Dictionary in company.map_def()["scenery"]:
		busy.append(Company.rect_of(s["r"]))
	for r: Dictionary in company.map_def()["rails"]:
		busy.append(Company.rect_of(r["r"]).grow(1))
	var guard: int = 0
	while out.size() < n and guard < n * 6:
		guard += 1
		var p := Vector2(rng.randf_range(1.0, 47.0), rng.randf_range(3.0, float(company.sea_y()) - 1.0))
		var c := Vector2i(p)
		var ok: bool = not company.is_water(c)
		for q: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			ok = ok and not roads.has(c + q)
		for r: Rect2i in busy:
			ok = ok and not r.has_point(c)
		if ok:
			out.append(p)
	return out


func _disc(col: Color) -> Mesh:
	var m := CylinderMesh.new()
	m.top_radius = 1.0
	m.bottom_radius = 1.0
	m.height = 0.02
	m.radial_segments = 14
	m.rings = 1
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.roughness = 1.0
	m.material = mt
	return m


func _patches(n: int, col: Color, lo: float, hi: float) -> void:
	var xf: Array[Transform3D] = []
	var i: int = 0
	for p: Vector2 in _free_cells(int(n * Options.detail())):
		i += 1
		xf.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(lo, hi), 1, rng.randf_range(lo, hi) * 0.8)), ms.cell_to_world(p) + Vector3(0, 0.13 + (i % 5) * 0.004, 0)))
	var d: Mesh = _disc(col)
	Kit.multi_mesh(self, d, xf, (d as CylinderMesh).material)


func _scatter(model: String, n: int, s: float) -> void:
	var xf: Array[Transform3D] = []
	for p: Vector2 in _free_cells(int(n * Options.detail())):
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s * rng.randf_range(0.8, 1.2)), ms.cell_to_world(p) + Vector3(0, 0.1, 0)))
	Kit.multi(self, model, xf)


func _ground() -> void:
	match look:
		"navidad":
			_patches(420, Color("eef5fb"), 0.7, 2.4)
		"invierno":
			_patches(60, Color("dfeaf2"), 0.4, 1.2)
		"primavera", "valentin":
			_scatter("fl_margarita", 90, 0.8)
			_scatter("fl_rosa" if look == "valentin" else "fl_tulipan", 80, 0.8)
		"otono", "halloween":
			_patches(130, Color("d98a3a"), 0.15, 0.5)
			_patches(110, Color("c25a2a"), 0.12, 0.4)
		"verano":
			_scatter("fl_girasol", 60, 1.0)


## Adornos de la plaza y delante de cada edificio.
func _props() -> void:
	var hub: Vector3 = ms.rect_center(_hub())
	var list: Array = {
		"navidad": [["xmas_tree", Vector3(3.2, 0, 3.4), 2.0], ["snowman", Vector3(6.2, 0, 1.0), 1.2], ["gift", Vector3(1.8, 0, 4.6), 1.1], ["gift", Vector3(4.8, 0, 4.7), 0.9]],
		"halloween": [["pumpkin", Vector3(3.2, 0, 3.4), 2.2], ["pumpkin", Vector3(5.2, 0, 3.8), 1.3], ["pumpkin", Vector3(1.6, 0, 4.4), 1.1]],
		"valentin": [["heart_arch", Vector3(3.2, 0.2, 3.9), 2.1], ["p_rosas", Vector3(5.4, 0, 4.0), 1.6], ["p_rosas", Vector3(1.0, 0, 4.0), 1.6]],
		"primavera": [["p_centro", Vector3(3.2, 0, 3.6), 2.2]],
		"verano": [["pot_girasol", Vector3(3.2, 0, 3.6), 1.9], ["pot_girasol", Vector3(4.6, 0, 3.8), 1.6]],
	}.get(look, [])
	for e: Array in list:
		Kit.m3(str(e[0]), self, hub + (e[1] as Vector3), float(e[2]), 0.6)
	# Adornos ganados en los pases: rodean la plaza
	var hs := Vector2(_hub().size) * ms.cell_size() / 2.0
	for i: int in company.decor.size():
		var m: String = str(company.decor[i])
		var side: int = i / 9
		var at := Vector3(hs.x - 0.9, 0.1, -hs.y + 1.4 + (i % 9) * (hs.y * 2.0 - 2.6) / 8.0) if side == 0 else Vector3(-hs.x + 1.2 + (i % 9) * (hs.x * 2.0 - 2.4) / 8.0, 0.1, hs.y - 0.5)
		Kit.m3(m, self, hub + at, {"lighthouse": 0.45, "xmas_tree": 1.7, "tree": 1.5, "sailboat": 1.1, "heart_arch": 1.5, "snowman": 1.4}.get(m, 2.0), 0.6)
	var gate: String = {"navidad": "xmas_tree", "halloween": "pumpkin", "valentin": "p_rosas", "primavera": "pot_tulipan", "verano": "pot_girasol"}.get(look, "")
	if gate == "":
		return
	var i: int = 0
	for b: Dictionary in company.buildings:
		if not (b.has("factory") or b.has("cafe")) or int(b["uid"]) == ms.inside:
			continue
		i += 1
		var r: Rect2i = company.brect(b)
		var dir := Vector3(company.road_side(b).x, 0, company.road_side(b).y)
		var side := Vector3(dir.z, 0, -dir.x)
		var c: Vector3 = ms.rect_center(r)
		var half := Vector2(r.size) * ms.cell_size() / 2.0
		var dep: float = absf(dir.x) * half.x + absf(dir.z) * half.y
		var wid: float = absf(side.x) * half.x + absf(side.z) * half.y
		Kit.m3(gate, self, c + dir * (dep - 0.9) + side * (wid - 1.0), {"xmas_tree": 0.85, "pumpkin": 0.9}.get(gate, 1.3), 0.6)
		if look == "navidad" and i % 2 == 0:
			Kit.m3("snowman", self, c + dir * (dep - 0.9) - side * (wid - 1.0), 0.85, 0.8)


func _hub() -> Rect2i:
	for s: Dictionary in company.map_def()["scenery"]:
		if str(s["t"]) == "centro":
			return Company.rect_of(s["r"])
	return Rect2i(20, 14, 8, 6)


## Gente por la acera: cada persona va y viene por delante de una parcela ocupada o de la plaza.
func _people() -> void:
	var fronts: Array = []
	for b: Dictionary in company.buildings:
		if b.has("factory") or b.has("cafe"):
			fronts.append([company.brect(b), company.road_side(b)])
	fronts.append([_hub(), Vector2i(0, 1)])
	fronts.append([_hub(), Vector2i(1, 0)])
	# Vecinos del barrio: más cuantos más viven en él
	var folk: int = 0 if ms.inside >= 0 else mini(8, ceili(Hood.pop(company) / 60.0))
	var homes: Array = company.map_def()["homes"]
	for i: int in folk:
		fronts.append([Company.rect_of(homes[i % homes.size()]) if i % 2 == 0 else Rect2i(18, -8, 5, 5), Vector2i(0, 1)])
	# Vistos desde dentro de una fábrica miden lo mismo que sus trabajadores
	var size: float = Kit.FOLK if ms.inside < 0 else 0.88 / FactoryScreen.OUTSIDE
	var n: int = mini(int((12 + folk) * Options.detail()), fronts.size() * 2 + 1)
	for i: int in n:
		var fr: Array = fronts[fronts.size() - 1 - i if i < folk else (i - folk) % fronts.size()]
		var r: Rect2i = fr[0]
		var d := Vector3((fr[1] as Vector2i).x, 0, (fr[1] as Vector2i).y)
		var side := Vector3(d.z, 0, -d.x)
		var half := Vector2(r.size) * ms.cell_size() / 2.0
		var dep: float = absf(d.x) * half.x + absf(d.z) * half.y + 0.22
		var wid: float = absf(side.x) * half.x + absf(side.z) * half.y - 0.6
		var c: Vector3 = ms.rect_center(r)
		var node := Node3D.new()
		add_child(node)
		Kit.m3("person_%d" % ((i * 5 + 1) % 6), node, Vector3.ZERO, size)
		if i % 4 == 1:
			Kit.m3("dog", node, Vector3(0.65, 0, 0.4) * size, size)
		walkers.append({"node": node, "a": c + d * dep - side * wid, "b": c + d * dep + side * wid, "t": rng.randf(), "v": rng.randf_range(0.5, 0.75) / (wid * 2.0), "dir": 1.0 if i % 2 == 0 else -1.0, "wait": 0.0, "folk": i < folk, "voice": 1 + i % 4})


# ---------------------------------------------------------------- deseos de la gente
## Cada tanto alguien que se ve en pantalla refunfuña y enseña encima lo que necesita o le apetece.
const WISH_EVERY: Vector2 = Vector2(9.0, 17.0)
const WISH_TIME: float = 4.5
## Necesidad del barrio: [dibujo, frase].
const NEEDS: Dictionary = {
	"comida": ["loaf", "«Aquí falta comida.» Abre o mejora el supermercado, la panadería o Alimentación."],
	"ropa": ["p_camiseta", "«No hay dónde comprar ropa.» Abre o mejora la tienda de ropa o la fábrica Textil."],
	"trabajo": ["forklift", "«Busco trabajo.» Contrata más empleados o mejora tus edificios."],
	"luz": ["p_led", "«Otra vez sin luz.» Construye la central solar en el barrio."],
}
## Antojo: [dibujo, lo que pide, edificio que lo vende].
const WANTS: Array = [
	["donut", "una rosquilla", "cafeteria"], ["cup_coffee", "un café", "cafeteria"], ["croissant", "un cruasán", "panaderia"],
	["burger", "una hamburguesa", "foodtruck"], ["fries", "unas patatas", "foodtruck"], ["lollipop", "una piruleta", "golosinas"],
	["toy_teddy", "un peluche", "jugueteria"], ["p_rosas", "un ramo de rosas", "floristeria"], ["p_libro", "un libro", "papeleria"],
	["p_jabon", "jabón", "limpieza"], ["p_sudadera", "una sudadera", "ropa"], ["p_yogur", "un yogur", "alimentacion"], ["p_movil", "un móvil nuevo", "electronica"],
]
var _wish_t: float = 6.0
var wish: Dictionary = {}


## Lo que pide una persona: {need, icon, text}. Los del barrio, sobre todo lo que más falta.
func wish_for(folk: bool) -> Dictionary:
	if folk and rng.randf() < 0.65:
		var w: String = Hood.worst(company)
		if Hood.cover(company, w) < 0.995:
			return {"need": true, "icon": str(NEEDS[w][0]), "text": str(NEEDS[w][1])}
	var e: Array = WANTS[rng.randi_range(0, WANTS.size() - 1)]
	var there: bool = company.buildings.any(func(b: Dictionary) -> bool: return str(b["kind"]) == str(e[2]))
	return {"need": false, "icon": str(e[0]), "text": "«Me apetece %s.» %s" % [e[1], "Ya lo vendes en tu negocio de %s." % str(Catalog.item(str(e[2]))["name"]) if there else "Se vende con: %s." % str(Catalog.item(str(e[2]))["name"])]}


func _tick_wishes(delta: float) -> void:
	if ms.inside >= 0:
		return
	if not wish.is_empty():
		wish["left"] = float(wish["left"]) - delta
		var h: Node3D = wish["holder"]
		var left: float = float(wish["left"])
		h.position.y = 3.1 + sin(_t * 3.0) * 0.08
		h.scale = Vector3.ONE * clampf(minf((WISH_TIME - left) / 0.25, left / 0.25), 0.01, 1.0)
		if left <= 0.0:
			h.queue_free()
			wish = {}
		return
	_wish_t -= delta
	if _wish_t > 0.0:
		return
	_wish_t = rng.randf_range(WISH_EVERY.x, WISH_EVERY.y)
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null or cam.size > 58.0:
		return
	var box: Rect2 = Rect2(60, 190, 600, get_viewport().get_visible_rect().size.y - 460)
	var seen: Array = walkers.filter(func(w: Dictionary) -> bool: return box.has_point(cam.unproject_position((w["node"] as Node3D).global_position)))
	if not seen.is_empty():
		speak(seen[rng.randi_range(0, seen.size() - 1)])


## Burbuja sobre la cabeza, como los avisos de las fábricas, y su gruñido.
func speak(w: Dictionary) -> void:
	var e: Dictionary = wish_for(bool(w["folk"]))
	var h := Node3D.new()
	h.name = "Wish"
	(w["node"] as Node3D).add_child(h)
	h.position = Vector3(0, 3.1, 0)
	h.scale = Vector3.ONE * 0.01
	var bg := Sprite3D.new()
	bg.texture = ms.life._disc(Color("ff8a1f") if bool(e["need"]) else Color("4aa8f0"))
	bg.pixel_size = 0.04
	bg.render_priority = 6
	var ic := Sprite3D.new()
	ic.texture = Kit.icon_texture("m_" + str(e["icon"]))
	ic.pixel_size = 2.5 / 192.0
	ic.render_priority = 7
	for sp: Sprite3D in [bg, ic]:
		sp.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sp.no_depth_test = true
		sp.shaded = false
		h.add_child(sp)
	w["wait"] = WISH_TIME
	wish = {"holder": h, "left": WISH_TIME, "text": e["text"], "need": e["need"], "walker": w}
	Sfx.play("grunt%d" % int(w["voice"]), rng.randf_range(0.9, 1.12))


## Al tocar la burbuja, lo que dice con palabras ("" si no se ha tocado).
func wish_hit(p: Vector2, cam: Camera3D) -> String:
	if wish.is_empty() or cam.unproject_position((wish["holder"] as Node3D).global_position).distance_to(p) > 58.0:
		return ""
	return str(wish["text"])


func _process(delta: float) -> void:
	_t += delta
	_tick_wishes(delta)
	for w: Dictionary in walkers:
		var n: Node3D = w["node"]
		if float(w["wait"]) > 0.0:
			w["wait"] = float(w["wait"]) - delta
			continue
		w["t"] = float(w["t"]) + delta * float(w["v"]) * float(w["dir"])
		if float(w["t"]) >= 1.0 or float(w["t"]) <= 0.0:
			w["t"] = clampf(float(w["t"]), 0.0, 1.0)
			w["dir"] = -float(w["dir"])
			w["wait"] = rng.randf_range(0.5, 3.0)
		var a: Vector3 = w["a"]
		var b: Vector3 = w["b"]
		var dir: Vector3 = (b - a).normalized() * float(w["dir"])
		n.position = a.lerp(b, float(w["t"]))
		n.rotation.y = lerp_angle(n.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 6.0))


## Copos, pétalos, hojas, corazones o lluvia por delante del mapa.
class SkyFx:
	extends Control
	var kind: String = ""
	var bits: Array[Dictionary] = []

	func _init(k: String) -> void:
		kind = k
		name = "Sky"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var n: int = int({"nieve": 70, "lluvia": 90}.get(k, 22) * Options.detail())
		for i: int in n:
			bits.append({"p": Vector2(randf() * 720.0, randf() * 1400.0), "s": randf_range(0.6, 1.4), "a": randf() * TAU})

	func _process(delta: float) -> void:
		for b: Dictionary in bits:
			var s: float = b["s"]
			b["a"] = float(b["a"]) + delta * 1.6
			var v := Vector2(sin(float(b["a"])) * 26.0, 62.0 * s)
			if kind == "lluvia":
				v = Vector2(-150.0, 1150.0 * s)
			var p: Vector2 = (b["p"] as Vector2) + v * delta
			if p.y > size.y + 20.0:
				p = Vector2(randf() * 900.0, -20.0)
			b["p"] = Vector2(fposmod(p.x + 20.0, 940.0) - 20.0, p.y)
		queue_redraw()

	func _draw() -> void:
		for i: int in bits.size():
			var b: Dictionary = bits[i]
			var p: Vector2 = b["p"]
			var s: float = b["s"]
			match kind:
				"nieve":
					draw_circle(p, 3.6 * s, Color(1, 1, 1, 0.85))
				"lluvia":
					draw_line(p, p + Vector2(-4, 26) * s, Color(0.75, 0.88, 1.0, 0.5), 2.0)
				"corazones":
					var c := Color("ff5f8f") if i % 2 == 0 else Color("ff9ec4")
					draw_circle(p + Vector2(-4, 0) * s, 5.0 * s, c)
					draw_circle(p + Vector2(4, 0) * s, 5.0 * s, c)
					draw_colored_polygon(PackedVector2Array([p + Vector2(-8.5, 2) * s, p + Vector2(8.5, 2) * s, p + Vector2(0, 13) * s]), c)
				_:
					draw_set_transform(p, float(b["a"]), Vector2(1.0, 0.5 + 0.4 * absf(sin(float(b["a"])))))
					draw_circle(Vector2.ZERO, 7.0 * s, [Color("ffc4dc"), Color("ffe2ee")][i % 2] if kind == "petalos" else [Color("e08a2e"), Color("c9502a"), Color("e8b93a")][i % 3])
					draw_set_transform(Vector2.ZERO)
