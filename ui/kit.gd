class_name Kit
extends RefCounted
## Piezas de interfaz y utilidades 3D para las capturas de diseño.

const NAVY := Color("1d2b5e")
const BLUE := Color("2f74d8")
const BLUE_D := Color("1f4fa3")
const ORANGE := Color("ff9f1c")
const GREEN := Color("3cbf4f")
const CREAM := Color("fff8ec")
const WHITE := Color("ffffff")
const RED := Color("ef3b4a")

## Tamaño mínimo de letra: por debajo no se lee bien en un móvil.
const MIN_TEXT: int = 18

static var _font: Font
static var _mat: StandardMaterial3D
static var _glow: StandardMaterial3D


static func font() -> Font:
	if _font == null:
		if ResourceLoader.exists("res://assets/fonts/LilitaOne-Regular.ttf"):
			_font = load("res://assets/fonts/LilitaOne-Regular.ttf")
		else:
			var v := FontVariation.new()
			v.base_font = ThemeDB.fallback_font
			v.variation_embolden = 0.85
			_font = v
	return _font


# ---------------- 3D ----------------
static func mat(glow: bool = false) -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.roughness = 0.55
		_mat.metallic_specular = 0.4
		_glow = _mat.duplicate()
		_glow.emission_enabled = true
		_glow.emission = Color(1.0, 0.8, 0.25)
		_glow.emission_energy_multiplier = 0.3
	return _glow if glow else _mat


## Escala de la gente en el mapa: una persona mide algo más de un tercio de una nave de una planta.
const FOLK: float = 0.52


static func m3(model: String, parent: Node, pos: Vector3 = Vector3.ZERO, s: float = 1.0, ry: float = 0.0, glow: bool = false) -> Node3D:
	var node: Node3D = (load("res://assets/models/v2/%s.glb" % model) as PackedScene).instantiate()
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat(glow)
	if Gait.is_folk(model):
		Gait.add(node, model, glow)
	parent.add_child(node)
	node.position = pos
	node.scale = Vector3.ONE * s
	node.rotation.y = ry
	return node


static func box3(parent: Node, size: Vector3, pos: Vector3, color: Color, unshaded: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var mt := StandardMaterial3D.new()
	mt.albedo_color = color
	mt.roughness = 0.9
	if unshaded:
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if color.a < 1.0:
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = mt
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	return mi


static func label3(parent: Node, text: String, pos: Vector3, size: int = 64, color: Color = WHITE) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font()
	l.font_size = size
	l.outline_size = 16
	l.modulate = color
	l.outline_modulate = NAVY
	l.pixel_size = 0.004
	l.position = pos
	parent.add_child(l)
	return l


static func world(parent: Node, bg: Color, ambient: Color, sun_dir: Vector3 = Vector3(-46, -28, 0)) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# La suma de luces se queda en 1 para que los claros no se quemen; las sombras tiran a azul
	env.ambient_light_color = ambient.lerp(Color("b9c8ee"), 0.8)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	we.environment = env
	parent.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = sun_dir
	sun.light_color = Color("ffe9c4")
	sun.light_energy = 0.8
	sun.shadow_enabled = Options.shadows()
	sun.add_to_group("sun")
	sun.shadow_opacity = 0.75
	sun.shadow_blur = 2.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	parent.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 150, 0)
	fill.light_color = Color("cfe0ff")
	fill.light_energy = 0.1
	parent.add_child(fill)


static var _mesh_cache: Dictionary = {}


## Muchas copias de un modelo en una sola llamada de dibujo (matas, árboles, farolas…).
static func multi(parent: Node, model: String, xf: Array[Transform3D]) -> MultiMeshInstance3D:
	if not _mesh_cache.has(model):
		var src: Node3D = (load("res://assets/models/v2/%s.glb" % model) as PackedScene).instantiate()
		_mesh_cache[model] = MeshBaker.model_mesh(src)
		src.free()
	return multi_mesh(parent, _mesh_cache[model], xf, mat())


static func multi_mesh(parent: Node, mesh: Mesh, xf: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i: int in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = material
	parent.add_child(mi)
	return mi


static var _shadow_mat: StandardMaterial3D


## Sombra de contacto: mancha suave en el suelo, bajo máquinas y muebles.
static func shadow(parent: Node, pos: Vector3, size: Vector2) -> void:
	if _shadow_mat == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 64:
				var q := Vector2(absf(x - 31.5), absf(y - 31.5)) / 32.0
				var d: float = maxf(q.x, q.y) * 0.6 + q.length() * 0.4
				img.set_pixel(x, y, Color(0.05, 0.08, 0.2, 0.42 * (1.0 - smoothstep(0.55, 1.0, d))))
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.albedo_texture = ImageTexture.create_from_image(img)
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.render_priority = 1
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size * 1.35
	pm.material = _shadow_mat
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)


static func camera(parent: Node, pos: Vector3, target: Vector3, fov: float = 40.0) -> Camera3D:
	var c := Camera3D.new()
	c.keep_aspect = Camera3D.KEEP_WIDTH
	c.fov = fov
	parent.add_child(c)
	c.position = pos
	c.look_at(target)
	c.current = true
	return c


const ICONS: String = "res://assets/icons/"


## Imagen pre-renderizada (tools/render_icons.tscn). Las miniaturas 3D en tiempo real se ven
## como ruido en muchos móviles (SubViewport transparente en GLES3), así que la interfaz usa PNG.
static func icon_texture(key: String) -> Texture2D:
	var path: String = ICONS + key + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _icon_rect(px: float, tex: Texture2D) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.texture = tex
	return tr


## Miniatura de un modelo para la interfaz (PNG pre-renderizado si existe).
static func thumb(model: String, px: float, ry: float = 0.5, pitch: float = 30.0, zoom: float = 1.0) -> TextureRect:
	var tex: Texture2D = icon_texture("m_" + model)
	if tex != null:
		return _icon_rect(px, tex)
	return thumb_live(model, px, ry, pitch, zoom)


## Personaje o adorno grande, ya dibujado (p_*). En algunos móviles las miniaturas en vivo salen en blanco.
static func portrait(model: String, px: float) -> TextureRect:
	var tex: Texture2D = icon_texture("p_" + model)
	return _icon_rect(px, tex) if tex != null else thumb(model, px)


## Edificio en un nivel concreto, ya dibujado (n_*); si falta, el dibujo general.
static func level_pic(id: String, level: int, px: float) -> TextureRect:
	var tex: Texture2D = icon_texture("n_%s_%d" % [id, level])
	if tex == null:
		tex = icon_texture("b_" + id)
	var tr: TextureRect = _icon_rect(px, tex)
	tr.name = "Picture"
	return tr


## Miniatura 3D renderizada en tiempo real (solo para generar los PNG).
static func thumb_live(model: String, px: float, ry: float = 0.5, pitch: float = 30.0, zoom: float = 1.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = Vector2i(int(px * 2), int(px * 2))
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tr.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dfe6ff")
	env.ambient_light_energy = 0.9
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.0
	vp.add_child(sun)
	var node := m3(model, vp, Vector3.ZERO, 1.0, ry)
	var aabb := AABB()
	for mi: Node in node.find_children("*", "MeshInstance3D", true, false):
		aabb = aabb.merge((mi as MeshInstance3D).get_aabb()) if aabb.size != Vector3.ZERO else (mi as MeshInstance3D).get_aabb()
	var center := aabb.get_center()
	var radius: float = aabb.size.length() * 0.5 / zoom
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = radius * 2.0
	vp.add_child(cam)
	var dir := Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
	cam.look_at_from_position(center + dir * radius * 4.0, center)
	tr.texture = vp.get_texture()
	return tr


## Miniatura de una escena construida por código (builder recibe el nodo raíz).
static func thumb_build(builder: Callable, px: float, yaw: float = 0.6, pitch: float = 28.0, zoom: float = 1.0) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(px, px)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.size = Vector2i(int(px * 2), int(px * 2))
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tr.add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("dfe6ff")
	env.ambient_light_energy = 0.55
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.75
	vp.add_child(sun)
	var root := Node3D.new()
	vp.add_child(root)
	builder.call(root)
	root.rotation.y = yaw
	var aabb := _aabb(root, Transform3D.IDENTITY)
	var center := aabb.get_center()
	var radius: float = aabb.size.length() * 0.5 / zoom
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = radius * 1.7
	vp.add_child(cam)
	var dir := Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch)))
	cam.look_at_from_position(center + dir * radius * 4.0, center)
	tr.texture = vp.get_texture()
	return tr


static func _aabb(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first: bool = true
	for c: Node in n.get_children():
		if not (c is Node3D):
			continue
		var cx: Transform3D = xf * (c as Node3D).transform
		var box := AABB()
		var has: bool = false
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			box = cx * (c as MeshInstance3D).get_aabb()
			has = true
		var sub: AABB = _aabb(c, cx)
		if sub.size != Vector3.ZERO:
			box = box.merge(sub) if has else sub
			has = true
		if has:
			out = box if first else out.merge(box)
			first = false
	return out


# ---------------- 2D ----------------
static func sb(bg: Color, radius: int = 22, border: Color = Color.TRANSPARENT, bw: int = 0, bottom: int = 0, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.border_color = border if border != Color.TRANSPARENT else bg.darkened(0.3)
	s.set_border_width_all(bw)
	s.border_width_bottom = bw + bottom
	s.set_content_margin_all(pad)
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 4)
	s.anti_aliasing_size = 1.2
	return s


static func panel(bg: Color, radius: int = 22, bottom: int = 6, pad: int = 10, border: Color = Color.TRANSPARENT, bw: int = 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, radius, border, bw, bottom, pad))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func text(t: String, size: int, color: Color = WHITE, outline: int = 0, outline_color: Color = NAVY) -> Label:
	var l := Label.new()
	l.text = t
	var ls := LabelSettings.new()
	ls.font = font()
	ls.font_size = maxi(size, MIN_TEXT) if not Options.big_text else int(maxi(size, MIN_TEXT) * (1.18 if size < 26 else 1.06))
	ls.font_color = color
	ls.outline_size = outline
	ls.outline_color = outline_color
	if outline > 0:
		ls.shadow_color = Color(0, 0, 0, 0.3)
		ls.shadow_offset = Vector2(0, 3)
		ls.shadow_size = 1
	l.label_settings = ls
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func hbox(sep: int = 8) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func vbox(sep: int = 4) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", sep)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func star_points(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k: int in 10:
		var rr: float = r if k % 2 == 0 else r * 0.48
		pts.append(c + Vector2(sin(k * PI / 5.0), -cos(k * PI / 5.0)) * rr)
	return pts


## Icono dibujado a mano: coin, gem, plus, star, timer, undo, hammer, shuffle, bulb, rotate, shredder, play, person, person_empty, box, truck, lock.
static func icon(kind: String, px: float, color: Color = NAVY) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void: _draw_icon(c, kind, px, color))
	return c


static func _draw_icon(c: Control, kind: String, s: float, col: Color) -> void:
	var m := Vector2(s, s) / 2.0
	var w: float = s * 0.11
	match kind:
		"finish":
			# Brocha con un destello: puesto de Acabado
			c.draw_line(Vector2(s * 0.86, s * 0.12), Vector2(s * 0.56, s * 0.44), Color("c98b4e"), s * 0.13)
			c.draw_colored_polygon(PackedVector2Array([Vector2(s * 0.44, s * 0.36), Vector2(s * 0.66, s * 0.58), Vector2(s * 0.56, s * 0.68), Vector2(s * 0.34, s * 0.46)]), Color("8d98b8"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(s * 0.34, s * 0.46), Vector2(s * 0.56, s * 0.68), Vector2(s * 0.36, s * 0.9), Vector2(s * 0.08, s * 0.92), Vector2(s * 0.12, s * 0.64)]), Color("e0559f"))
			var q := Vector2(s * 0.24, s * 0.22)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -s * 0.2), q + Vector2(s * 0.05, -s * 0.05), q + Vector2(s * 0.2, 0), q + Vector2(s * 0.05, s * 0.05), q + Vector2(0, s * 0.2), q + Vector2(-s * 0.05, s * 0.05), q + Vector2(-s * 0.2, 0), q + Vector2(-s * 0.05, -s * 0.05)]), Color("ffc21f"))
		"coin":
			c.draw_circle(m, s * 0.46, Color("b7790b"))
			c.draw_circle(m - Vector2(0, s * 0.03), s * 0.42, Color("ffcf2e"))
			c.draw_circle(m - Vector2(0, s * 0.03), s * 0.3, Color("f4b51b"))
			c.draw_string(font(), Vector2(m.x - s * 0.13, m.y + s * 0.17), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * 0.5), Color("fff1a8"))
		"gem":
			var pts := PackedVector2Array([m + Vector2(-0.42, -0.15) * s, m + Vector2(-0.22, -0.38) * s, m + Vector2(0.22, -0.38) * s, m + Vector2(0.42, -0.15) * s, m + Vector2(0, 0.42) * s])
			c.draw_colored_polygon(pts, Color("c457ff"))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-0.22, -0.38) * s, m + Vector2(0.22, -0.38) * s, m + Vector2(0.1, -0.15) * s, m + Vector2(-0.1, -0.15) * s]), Color("e7b4ff"))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-0.42, -0.15) * s, m + Vector2(0.42, -0.15) * s, m + Vector2(0, 0.42) * s]), Color("9a35e0"))
		"plus":
			c.draw_rect(Rect2(m - Vector2(s * 0.3, w), Vector2(s * 0.6, w * 2)), WHITE)
			c.draw_rect(Rect2(m - Vector2(w, s * 0.3), Vector2(w * 2, s * 0.6)), WHITE)
		"star":
			c.draw_colored_polygon(star_points(m, s * 0.48), Color("b7790b"))
			c.draw_colored_polygon(star_points(m - Vector2(0, s * 0.02), s * 0.4), Color("ffd21f"))
		"timer":
			c.draw_circle(m + Vector2(0, s * 0.06), s * 0.4, Color("c0392b"))
			c.draw_circle(m + Vector2(0, s * 0.06), s * 0.31, WHITE)
			c.draw_rect(Rect2(m.x - s * 0.07, m.y - s * 0.46, s * 0.14, s * 0.12), Color("c0392b"))
			c.draw_line(m + Vector2(0, s * 0.06), m + Vector2(0, -s * 0.16), NAVY, w * 0.7)
			c.draw_line(m + Vector2(0, s * 0.06), m + Vector2(s * 0.15, s * 0.1), NAVY, w * 0.7)
		"undo":
			c.draw_arc(m + Vector2(0, s * 0.08), s * 0.28, -PI * 0.95, PI * 0.5, 20, col, w * 1.3, true)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-0.46, -0.02) * s, m + Vector2(-0.12, -0.02) * s, m + Vector2(-0.29, -0.32) * s]), col)
		"rotate":
			c.draw_arc(m, s * 0.3, 0.3, PI - 0.3, 16, Color("ff9f1c"), w * 1.2, true)
			c.draw_arc(m, s * 0.3, PI + 0.3, TAU - 0.3, 16, Color("ff9f1c"), w * 1.2, true)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-0.45, 0.02) * s, m + Vector2(-0.15, 0.02) * s, m + Vector2(-0.3, 0.25) * s]), Color("ff9f1c"))
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(0.45, -0.02) * s, m + Vector2(0.15, -0.02) * s, m + Vector2(0.3, -0.25) * s]), Color("ff9f1c"))
		"hammer":
			c.draw_line(m + Vector2(-0.3, 0.38) * s, m + Vector2(0.12, -0.08) * s, Color("b5651d"), w * 1.4)
			var head := PackedVector2Array([m + Vector2(-0.12, -0.25) * s, m + Vector2(0.12, -0.45) * s, m + Vector2(0.42, -0.1) * s, m + Vector2(0.18, 0.1) * s])
			c.draw_colored_polygon(head, Color("7f8aa3"))
		"shuffle":
			var cc := Color("2f74d8")
			c.draw_polyline(PackedVector2Array([m + Vector2(-0.42, -0.22) * s, m + Vector2(-0.15, -0.22) * s, m + Vector2(0.15, 0.22) * s, m + Vector2(0.32, 0.22) * s]), cc, w, true)
			c.draw_polyline(PackedVector2Array([m + Vector2(-0.42, 0.22) * s, m + Vector2(-0.15, 0.22) * s, m + Vector2(0.15, -0.22) * s, m + Vector2(0.32, -0.22) * s]), cc, w, true)
			for y: float in [-0.22, 0.22]:
				c.draw_colored_polygon(PackedVector2Array([m + Vector2(0.28, y - 0.12) * s, m + Vector2(0.46, y) * s, m + Vector2(0.28, y + 0.12) * s]), cc)
		"bulb":
			c.draw_circle(m - Vector2(0, s * 0.08), s * 0.28, Color("ffd21f"))
			c.draw_circle(m - Vector2(s * 0.08, s * 0.16), s * 0.08, Color("fff4b0"))
			c.draw_rect(Rect2(m.x - s * 0.14, m.y + s * 0.18, s * 0.28, s * 0.2), Color("7f8aa3"))
			for k: int in 5:
				var a: float = -PI / 2 + (k - 2) * 0.55
				c.draw_line(m - Vector2(0, s * 0.08) + Vector2(cos(a), sin(a)) * s * 0.36, m - Vector2(0, s * 0.08) + Vector2(cos(a), sin(a)) * s * 0.46, Color("ffb020"), w * 0.5)
		"shredder":
			c.draw_rect(Rect2(m.x - s * 0.38, m.y - s * 0.2, s * 0.76, s * 0.26), Color("7f8aa3"))
			c.draw_rect(Rect2(m.x - s * 0.3, m.y - s * 0.42, s * 0.6, s * 0.24), WHITE)
			for k: int in 5:
				c.draw_line(Vector2(m.x - s * 0.28 + k * s * 0.14, m.y + s * 0.08), Vector2(m.x - s * 0.28 + k * s * 0.14, m.y + s * 0.42), Color("aab3c8"), w * 0.5)
		"play":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-0.25, -0.35) * s, m + Vector2(0.38, 0) * s, m + Vector2(-0.25, 0.35) * s]), col)
		"person", "person_empty":
			if kind == "person":
				c.draw_circle(m + Vector2(0, -s * 0.12), s * 0.2, Color("ffc89a"))
				c.draw_arc(m + Vector2(0, -s * 0.16), s * 0.22, PI, TAU, 12, Color("ffc92b"), s * 0.14)
				c.draw_rect(Rect2(m.x - s * 0.3, m.y + s * 0.12, s * 0.6, s * 0.3), Color("ff8c1f"))
			else:
				c.draw_arc(m + Vector2(0, -s * 0.12), s * 0.2, 0, TAU, 16, Color("aab3c8"), w * 0.5)
				c.draw_rect(Rect2(m.x - s * 0.3, m.y + s * 0.12, s * 0.6, s * 0.3), Color("aab3c8"), false, w * 0.5)
		"gear":
			for i: int in 8:
				var a: float = i * TAU / 8.0
				var tooth := PackedVector2Array()
				for q: Vector2 in [Vector2(-0.07, 0.28), Vector2(0.07, 0.28), Vector2(0.07, 0.44), Vector2(-0.07, 0.44)]:
					tooth.append(m + (q * s).rotated(a))
				c.draw_colored_polygon(tooth, WHITE)
			c.draw_circle(m, s * 0.32, WHITE)
			c.draw_circle(m, s * 0.13, Color("2f74d8"))
		"trophy":
			var gold := Color("ffd21f")
			c.draw_arc(m - Vector2(s * 0.3, s * 0.12), s * 0.12, PI * 0.5, PI * 1.5, 10, gold, w * 0.8)
			c.draw_arc(m + Vector2(s * 0.3, -s * 0.12), s * 0.12, -PI * 0.5, PI * 0.5, 10, gold, w * 0.8)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-s * 0.3, -s * 0.34), m + Vector2(s * 0.3, -s * 0.34), m + Vector2(s * 0.18, s * 0.06), m + Vector2(-s * 0.18, s * 0.06)]), gold)
			c.draw_rect(Rect2(m.x - s * 0.06, m.y + s * 0.04, s * 0.12, s * 0.18), gold)
			c.draw_rect(Rect2(m.x - s * 0.22, m.y + s * 0.22, s * 0.44, s * 0.12), Color("c98a2c"))
		"lock":
			c.draw_arc(m - Vector2(0, s * 0.08), s * 0.2, PI, TAU, 12, Color("7f8aa3"), w * 1.1)
			c.draw_rect(Rect2(m.x - s * 0.3, m.y - s * 0.08, s * 0.6, s * 0.46), Color("ffc92b"))
			c.draw_circle(m + Vector2(0, s * 0.12), s * 0.07, NAVY)
		"truck":
			c.draw_rect(Rect2(m.x - s * 0.45, m.y - s * 0.25, s * 0.55, s * 0.4), WHITE)
			c.draw_rect(Rect2(m.x + s * 0.12, m.y - s * 0.1, s * 0.3, s * 0.25), WHITE)
			for x: float in [-0.25, 0.25]:
				c.draw_circle(m + Vector2(x * s, s * 0.22), s * 0.09, WHITE)
		"box":
			c.draw_rect(Rect2(m.x - s * 0.36, m.y - s * 0.3, s * 0.72, s * 0.62), Color("f2b84c"))
			c.draw_rect(Rect2(m.x - s * 0.08, m.y - s * 0.3, s * 0.16, s * 0.62), Color("f7e3b2"))


static func progress(width: float, height: float, value: float, fill: Color, star: bool = false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var r: float = height / 2.0
		c.draw_style_box(sb(Color("1b2a55"), int(r), Color.TRANSPARENT, 0, 0, 0), Rect2(0, 0, c.size.x, height))
		var fsb := sb(fill, int(r - 2), Color.TRANSPARENT, 0, 0, 0)
		fsb.shadow_size = 0
		c.draw_style_box(fsb, Rect2(2, 2, (c.size.x - 4) * value, height - 4))
		c.draw_rect(Rect2(r, 4, (c.size.x - 4) * value - r * 2, height * 0.22), Color(1, 1, 1, 0.35))
		if star:
			var p := Vector2(c.size.x * value, height / 2.0)
			c.draw_colored_polygon(star_points(p, height * 0.95), Color("b7790b"))
			c.draw_colored_polygon(star_points(p - Vector2(0, 1), height * 0.8), Color("ffd21f")))
	return c


static func badge(n: String) -> Control:
	var p := panel(RED, 16, 0, 2, WHITE, 3)
	p.custom_minimum_size = Vector2(30, 30)
	p.add_child(text(n, 18))
	return p


static func pill_button(t: String, bg: Color, size: int = 30, icon_kind: String = "", min_w: float = 0) -> PanelContainer:
	var p := panel(bg, 22, 8, 10, bg.darkened(0.35), 3)
	p.custom_minimum_size = Vector2(min_w, 0)
	var row := hbox(10)
	if icon_kind != "":
		row.add_child(icon(icon_kind, size * 1.1, WHITE))
	row.add_child(text(t, size, WHITE, 8, bg.darkened(0.5)))
	p.add_child(row)
	return p


## Sitúa un Control en el lienzo de 720 x 1280.
static func place(root: Control, node: Control, pos: Vector2, size: Vector2 = Vector2.ZERO) -> Control:
	root.add_child(node)
	node.position = pos
	if size != Vector2.ZERO:
		node.size = size
	return node


static func top_bar(root: Control, level: String, value: float) -> void:
	var bar := panel(BLUE, 0, 6, 8, BLUE_D, 0)
	var st: StyleBoxFlat = bar.get_theme_stylebox("panel")
	st.corner_radius_bottom_left = 26
	st.corner_radius_bottom_right = 26
	place(root, bar, Vector2(0, 0), Vector2(720, 116))
	var row := hbox(12)
	bar.add_child(row)
	var logo := vbox(-14)
	var s1 := text("SORT", 40, Color("ffd21f"), 12, Color("8a1d22"))
	var s2 := text("FACTORY", 32, Color("ff5a3c"), 11, NAVY)
	logo.add_child(s1)
	logo.add_child(s2)
	logo.rotation_degrees = -4
	row.add_child(logo)
	var lv := vbox(6)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lt := text(level, 17, WHITE, 6)
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lv.add_child(lt)
	lv.add_child(progress(150, 18, value, Color("ffc21f")))
	row.add_child(lv)
	row.add_child(_chip("coin", "3.500"))
	row.add_child(_chip("gem", "78"))


static func _chip(kind: String, value: String) -> Control:
	var p := panel(Color("16306e"), 20, 0, 4)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := hbox(2)
	row.add_child(icon(kind, 34))
	var t := text(value, 22, WHITE, 6)
	t.custom_minimum_size = Vector2(52 if value.length() > 2 else 30, 0)
	row.add_child(t)
	var plus := panel(GREEN if kind == "coin" else Color("b04cf0"), 9, 3, 1)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.add_child(icon("plus", 22))
	row.add_child(plus)
	p.add_child(row)
	return p


static func bottom_nav(root: Control, active: int) -> void:
	var bar := panel(BLUE, 0, 0, 0, BLUE_D, 0)
	place(root, bar, Vector2(0, 1166), Vector2(720, 114))
	var row := hbox(0)
	bar.add_child(row)
	var items := [["station_red", "FÁBRICA"], ["gear", "PUZZLES"], ["box", "PEDIDOS"], ["truck", "MERCADO"], ["wheelie_green", "RECICLAJE"]]
	for i: int in items.size():
		var cell := panel(Color("5aa0ff") if i == active else Color(0, 0, 0, 0), 0, 0, 2)
		(cell.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 0
		cell.custom_minimum_size = Vector2(144, 114)
		var col := vbox(-2)
		col.add_child(thumb(items[i][0], 64, 0.5, 25.0))
		col.add_child(text(items[i][1], 19, WHITE, 6))
		cell.add_child(col)
		row.add_child(cell)


static func toolbar(root: Control, tools: Array, y: float = 1040) -> void:
	var p := panel(WHITE, 24, 6, 10)
	var row := hbox(14)
	p.add_child(row)
	for t: Array in tools:
		var cell := panel(Color("dfe6f3"), 16, 4, 6)
		cell.custom_minimum_size = Vector2(98, 104)
		var col := vbox(0)
		col.add_child(icon(t[0], 52))
		col.add_child(text(t[1], 17, NAVY))
		cell.add_child(col)
		var wrap := Control.new()
		wrap.custom_minimum_size = cell.custom_minimum_size
		wrap.add_child(cell)
		if t[2] != "":
			var b := badge(t[2])
			wrap.add_child(b)
			b.position = Vector2(76, -10)
		row.add_child(wrap)
	place(root, p, Vector2(0, y))
	p.reset_size()
	p.position.x = (720 - p.get_combined_minimum_size().x) / 2.0


static func objective(root: Control, title: String, value: float, time: String, y: float = 128) -> void:
	var p := panel(WHITE, 22, 6, 12)
	var col := vbox(8)
	col.add_child(text(title, 24, NAVY))
	var row := hbox(10)
	row.add_child(progress(430, 24, value, Color("ffbe1f"), true))
	row.add_child(icon("timer", 34))
	row.add_child(text(time, 26, NAVY))
	col.add_child(row)
	p.add_child(col)
	place(root, p, Vector2(70, y), Vector2(580, 0))


static func counters(root: Control, head: String, value: String, items: Array, y: float = 238) -> void:
	var p := panel(WHITE, 20, 6, 10)
	var row := hbox(14)
	var c0 := vbox(-6)
	c0.add_child(text(head, 22, NAVY))
	if value != "":
		c0.add_child(text(value, 40 if value.is_valid_int() else 24, NAVY))
	row.add_child(c0)
	var sep := ColorRect.new()
	sep.color = Color("d0d7e6")
	sep.custom_minimum_size = Vector2(3, 70)
	row.add_child(sep)
	for it: Array in items:
		var c := vbox(-4)
		c.add_child(thumb(it[0], 52))
		c.add_child(text(it[1], 20, NAVY))
		row.add_child(c)
	p.add_child(row)
	place(root, p, Vector2(0, y))
	p.reset_size()
	p.position.x = (720 - p.get_combined_minimum_size().x) / 2.0


static func combo(root: Control, l1: String, l2: String, pos: Vector2, rot: float = -8.0, size: int = 46) -> void:
	var col := vbox(-10)
	col.add_child(text(l1, size, Color("ffe14a"), 14, Color("b4520c")))
	col.add_child(text(l2, int(size * 0.72), Color("ffe14a"), 12, Color("b4520c")))
	place(root, col, pos)
	col.rotation_degrees = rot


static func sparkles(root: Control, center: Vector2, spread: float, seed_value: int = 3) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(root, c, Vector2.ZERO, Vector2(720, 1280))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var stars: Array = []
	for i: int in 16:
		stars.append([center + Vector2(rng.randf_range(-spread, spread), rng.randf_range(-spread * 0.6, spread * 0.6)), rng.randf_range(5, 14), [Color("fff36b"), Color("ffffff"), Color("ff8fd8"), Color("7fe7ff")][i % 4]])
	c.draw.connect(func() -> void:
		for s: Array in stars:
			c.draw_colored_polygon(star_points(s[0], s[1]), s[2]))


static func plate(root: Control, t: String, center: Vector2, bg: Color) -> void:
	var p := panel(bg.darkened(0.15), 10, 3, 4, WHITE, 2)
	p.add_child(text(t, 18, WHITE, 6, bg.darkened(0.6)))
	place(root, p, center)
	p.reset_size()
	p.position = center - p.get_combined_minimum_size() / 2.0


# ---------------------------------------------------------------- interacción
static func button(t: String, bg: Color, size: int = 28, min_w: float = 0.0, min_h: float = 76.0) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: Sfx.play("tap"))
	b.custom_minimum_size = Vector2(min_w, min_h)
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", size)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, WHITE)
	b.add_theme_color_override("font_disabled_color", Color("eef1f8"))
	b.add_theme_color_override("font_outline_color", bg.darkened(0.5))
	b.add_theme_constant_override("outline_size", 8)
	for st: String in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(st, sb(bg, 22, bg.darkened(0.35), 3, 6, 8))
	b.add_theme_stylebox_override("pressed", sb(bg.darkened(0.12), 22, bg.darkened(0.35), 3, 1, 8))
	b.add_theme_stylebox_override("disabled", sb(Color("a3abbf"), 22, Color("7d869c"), 3, 6, 8))
	return b


## Botón redondo de cerrar.
static func close_x(callback: Callable) -> Button:
	var b := button("✖", RED, 26, 64, 64)
	b.name = "Close"
	b.pressed.connect(callback)
	return b


## Hace pulsable un panel: llama a callback al soltar el dedo encima.
static func tappable(c: Control, callback: Callable) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		c.pivot_offset = c.size / 2.0
		if mb.pressed:
			Sfx.play("tap")
			c.scale = Vector2.ONE * 0.95
		else:
			c.scale = Vector2.ONE
			callback.call())
	return c


## Dibujo que acompaña al título de cada ventana.
const TITLE_ICONS: Dictionary = {
	"Recepción": "box", "Producción": "gear", "Empaquetado": "open_box", "Acabado": "gummy", "Expedición": "truck", "Pedidos": "box",
	"Mejorar": "station_green", "Agencia": "worker_idle", "Proveedor": "pallet_stack", "Paso 1": "pallet_stack", "Paso 2": "truck",
	"Logística": "truck", "Construir": "crate", "Parcela": "tree", "Descampado": "bush", "Barcos": "ferry", "Equipo": "worker_tablet",
	"Equipar": "container_blue", "Comprar": "pallet_stack", "Llevar": "forklift", "Patio": "rack", "Residuos": "wheelie_green", "Ajustes": "gear",
}


static func title_icon(title: String) -> String:
	for k: String in TITLE_ICONS:
		if title.begins_with(k):
			return TITLE_ICONS[k]
	return ""


## Ventana. Con `closable` lleva ✖ arriba y se cierra también tocando fuera.
static func modal(root: Control, title: String, width: float = 660.0, closable: bool = true) -> VBoxContainer:
	Sfx.play("whoosh")
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.09, 0.2, 0.62)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.name = "Modal"
	shade.add_to_group("modal")
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(center)
	var card := panel(CREAM, 30, 8, 18, ORANGE, 4)
	card.custom_minimum_size = Vector2(width, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	center.add_child(card)
	var col := vbox(14)
	card.add_child(col)
	if closable:
		shade.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modals.call_deferred(root))
	if title != "":
		var head := hbox(12)
		var pic: String = title_icon(title)
		if pic != "" and icon_texture("m_" + pic) != null:
			head.add_child(thumb(pic, 58))
		var tl := text(title, 34, NAVY)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.custom_minimum_size = Vector2(300, 0)
		if closable:
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.add_child(tl)
		if closable:
			head.add_child(close_x(func() -> void: close_modals(root)))
		col.add_child(head)
	card.pivot_offset = Vector2(width / 2.0, 200)
	card.scale = Vector2.ONE * 0.6
	card.create_tween().tween_property(card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return col


static func close_modals(root: Control) -> void:
	for c: Node in root.get_children():
		if c.is_in_group("modal"):
			root.remove_child(c)
			c.queue_free()


static func scroll(content: Control, h: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(0, h)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(content)
	return s


## `pic`: retrato de quien lo dice.
static func toast(root: Control, t: String, pic: String = "") -> void:
	var stack: VBoxContainer = root.get_node_or_null("Toasts")
	if stack == null:
		stack = vbox(8)
		stack.name = "Toasts"
		stack.alignment = BoxContainer.ALIGNMENT_BEGIN
		root.add_child(stack)
		stack.position = Vector2(60, 230)
		stack.size = Vector2(600, 0)
	# Con una ventana abierta el aviso va abajo, para no tapar el título ni la ✖
	stack.position.y = root.get_viewport_rect().size.y - 92.0 if root.get_node_or_null("Modal") != null else 230.0
	stack.move_to_front()
	var p := panel(NAVY, 22, 4, 12)
	var l := text(t, 22, WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(570 if pic == "" else 490, 0)
	if pic == "":
		p.add_child(l)
	else:
		var r := hbox(12)
		var face := panel(Color("cfe2ff"), 32, 0, 2)
		face.add_child(thumb(pic, 62))
		r.add_child(face)
		r.add_child(l)
		p.add_child(r)
	stack.add_child(p)
	if stack.get_child_count() > 3:
		stack.get_child(0).queue_free()
	var tw := p.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


static func attr(label: String, value: float, color: Color, note: String = "", label_w: float = 150.0, bar_w: float = 220.0, note_w: float = 130.0) -> HBoxContainer:
	var row := hbox(10)
	var l := text(label, 20, NAVY)
	l.custom_minimum_size = Vector2(label_w, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	var b := Bar.new(bar_w, 18, color)
	b.value = value
	row.add_child(b)
	var n := text(note, 18, NAVY)
	n.custom_minimum_size = Vector2(note_w, 0)
	row.add_child(n)
	return row
