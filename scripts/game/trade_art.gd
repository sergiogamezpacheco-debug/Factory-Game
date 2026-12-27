class_name TradeArt
extends RefCounted
## Aspecto de Limpieza, Papelería, Textil, Química, Metalurgia, Electrónica y Alta tecnología: su seña en el tejado,
## lo que suma cada nivel en el patio, las máquinas del interior y el puesto de acabado.

const DECOR: Dictionary = {"limpieza": "p_detergente", "papeleria": "p_lapices", "textil": "p_camiseta", "quimica": "p_botella", "metalurgia": "p_engranaje", "electronica": "p_chip", "tecnologia": "p_robot"}


static func s(n: Node, size: Vector3, at: Vector3, col: String) -> MeshInstance3D:
	return Build.slab(n, size, at, Color(col))


static func c(n: Node, r: float, h: float, at: Vector3, col: String, top: float = -1.0, seg: int = 16) -> MeshInstance3D:
	return Build.cyl(n, r, h, at, Color(col), top, seg)


## Cilindro tumbado a lo largo de z.
static func roll(n: Node, r: float, l: float, at: Vector3, col: String, along_x: bool = false) -> MeshInstance3D:
	var m := c(n, r, l, Vector3.ZERO, col)
	if along_x:
		m.rotation.z = PI / 2.0
	else:
		m.rotation.x = PI / 2.0
	m.position = at
	return m


static func ball(n: Node, r: float, at: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 20
	m.rings = 10
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.roughness = 0.5
	if col.a < 1.0:
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mt
	mi.mesh = m
	mi.position = at
	n.add_child(mi)
	return mi


static func hot(m: MeshInstance3D, col: String = "ffb020") -> void:
	m.material_override = WorkScreen.glow(Color(col))


# ---------------------------------------------------------------- fábrica (nivel 3 en adelante)
## La seña de cada una en el tejado (`y`) de la nave y su lateral.
static func roof(n: Node3D, id: String, hx: float, hz: float, hw: float, w: float, y: float) -> void:
	var x: float = hx - hw / 2.0 + 0.9
	var side: float = w / 2.0 - 0.8
	match id:
		"limpieza":
			Kit.m3("p_detergente", n, Vector3(x, y, hz + 0.3), 2.9, 0.3)
			for i: int in 7:
				ball(n, 0.16 + (i % 3) * 0.08, Vector3(x + 1.0 + i * 0.32, y + 0.35 + (i * 3 % 4) * 0.28, hz + (i % 2) * 0.5), Color(0.75, 0.95, 1.0, 0.65))
			for i: int in 2:
				c(n, 0.5, 2.0, Vector3(side, 0.12, hz - 1.0 + i * 1.3), ["4ac8c0", "ffd21f"][i])
				c(n, 0.52, 0.2, Vector3(side, 2.12, hz - 1.0 + i * 1.3), "ffffff", 0.2)
		"papeleria":
			var p := Node3D.new()
			n.add_child(p)
			p.position = Vector3(hx - 1.6, y + 0.38, hz + 0.2)
			p.rotation.z = -PI / 2.0
			c(p, 0.34, 2.6, Vector3(0, 0.4, 0), "ffb020", -1.0, 6)
			c(p, 0.34, 0.6, Vector3(0, 3.0, 0), "f2cf95", 0.08, 6)
			c(p, 0.09, 0.2, Vector3(0, 3.5, 0), "2b3352", 0.02, 6)
			c(p, 0.35, 0.4, Vector3(0, 0, 0), "ff5f8f", -1.0, 12)
			for i: int in 3:
				roll(n, 0.5, 0.95, Vector3(side, 0.62 if i < 2 else 1.5, hz - 1.0 + (i % 2) * 1.1 + (0.55 if i == 2 else 0.0)), "fffaf0", true)
		"textil":
			for i: int in 3:
				var q := Vector3(x + i * 1.25, y, hz + 0.2)
				c(n, 0.48, 0.14, q, "f2cf95")
				c(n, 0.34, 0.95, q + Vector3(0, 0.14, 0), ["2f8cff", "ffd21f", "3fcf5e"][i])
				c(n, 0.48, 0.14, q + Vector3(0, 1.09, 0), "f2cf95")
			for i: int in 5:
				roll(n, 0.26, 1.5, Vector3(side + (i % 2) * 0.1, 0.4 + (i / 2) * 0.5, hz - 0.9 + (i % 2) * 0.6), ["4aa8ff", "ff5f8f", "ffd21f", "8b5fd6", "7fe0c8"][i], true)
		"quimica":
			for i: int in 2:
				var q := Vector3(side, 1.0, hz - 1.0 + i * 1.6)
				ball(n, 0.68, q, Color("f4f7fb"))
				for a: int in 4:
					s(n, Vector3(0.08, 0.8, 0.08), Vector3(q.x + cos(a * PI / 2.0 + 0.8) * 0.5, 0.12, q.z + sin(a * PI / 2.0 + 0.8) * 0.5), "8d98b8")
			for i: int in 3:
				roll(n, 0.1, hw * 0.8, Vector3(hx, y + 0.16 + i * 0.26, hz - 0.9), ["3fcf5e", "ffd21f", "ff5f5f"][i], true)
			for i: int in 2:
				c(n, 0.22, 2.4, Vector3(x + 0.1 + i * 0.7, y, hz - 0.3), "ff9f1c" if i == 0 else "9a6bf0")
				c(n, 0.24, 0.25, Vector3(x + 0.1 + i * 0.7, y + 1.4, hz - 0.3), "ffffff")
		"metalurgia":
			c(n, 0.95, 1.7, Vector3(x + 0.3, y, hz - 0.2), "4b5468", 0.62, 20)
			hot(c(n, 0.6, 0.08, Vector3(x + 0.3, y + 1.7, hz - 0.2), "ffb020", -1.0, 20))
			c(n, 0.24, 2.6, Vector3(x + 1.8, y, hz - 0.8), "8a3a22")
			for px: float in [hx - 0.4, w / 2.0 - 0.25]:
				s(n, Vector3(0.18, 3.6, 0.18), Vector3(px, 0.12, hz + 1.95), "ffb020")
			s(n, Vector3(w / 2.0 - hx + 0.6, 0.24, 0.24), Vector3((w / 2.0 + hx) / 2.0 - 0.3, 3.7, hz + 1.95), "ffb020")
			s(n, Vector3(0.05, 1.1, 0.05), Vector3(side - 0.6, 2.6, hz + 1.95), "3b4256")
			s(n, Vector3(1.0, 0.22, 0.26), Vector3(side - 0.6, 2.4, hz + 1.95), "ef3b4a")
			for i: int in 2:
				Kit.m3("p_cable", n, Vector3(side, 0.12, hz - 1.0 + i * 1.2), 1.7, i)
		"electronica":
			Kit.m3("p_chip", n, Vector3(x + 0.6, y - 0.05, hz), 3.4, 0.0)
			for i: int in 2:
				c(n, 0.42, 1.6 + i * 0.4, Vector3(side, 0.12, hz - 1.0 + i * 1.3), "ff9f1c" if i == 0 else "2f8cff")
				c(n, 0.17, 0.2, Vector3(side, 1.72 + i * 0.4, hz - 1.0 + i * 1.3), "c9d1e2")
		"tecnologia":
			ball(n, 1.25, Vector3(x + 0.5, y - 0.1, hz), Color(0.55, 0.85, 1.0, 0.72))
			Kit.m3("p_dron", n, Vector3(hx + 1.3, y + 1.1, hz + 0.3), 2.2, 0.5)
			c(n, 0.05, 1.7, Vector3(hx + hw / 2.0 - 0.5, y, hz - 0.9), "8d98b8")
			var d := c(n, 0.12, 0.35, Vector3(hx + hw / 2.0 - 0.5, y + 1.5, hz - 0.9), "ffffff", 0.6)
			d.rotation.z = -0.7
			for i: int in 2:
				var p := s(n, Vector3(1.0, 0.05, 0.8), Vector3(side, 0.55, hz - 0.8 + i * 1.2), "2447a8")
				p.rotation.x = 0.5


# ---------------------------------------------------------------- lo que suma cada nivel
static func themed(n: Node3D, id: String, w: float, d: float, level: int) -> void:
	var front: float = d / 2.0 + 0.75
	var yard := Vector3(0.4, 0.1, d / 2.0 - 0.9)
	var acc: Color = Build._theme(id)["acc"]
	if level == 2:
		match id:
			"limpieza":
				for i: int in 2:
					c(n, 0.45, 0.6, yard + Vector3(i - 0.5, 0, 0), "ffffff", 0.4)
					c(n, 0.38, 0.05, yard + Vector3(i - 0.5, 0.6, 0), "ff9fc6" if i == 0 else "7fe0c8")
			"papeleria":
				s(n, Vector3(1.7, 0.6, 0.7), yard, "b98352")
				Kit.m3("p_agenda", n, yard + Vector3(-0.45, 0.6, 0), 0.9, 0.4)
				Kit.m3("p_folios", n, yard + Vector3(0.35, 0.6, 0), 0.7, 0.2)
			"textil":
				for x: float in [-0.9, 0.9]:
					s(n, Vector3(0.07, 1.2, 0.07), yard + Vector3(x, 0, 0), "8a5a2b")
				for i: int in 3:
					s(n, Vector3(0.5, 0.75, 0.03), yard + Vector3(-0.55 + i * 0.55, 0.4, 0), ["ff5f8f", "ffd21f", "4aa8ff"][i])
			"quimica":
				for i: int in 3:
					Kit.m3("barrel", n, yard + Vector3(-0.6 + i * 0.6, 0, (i % 2) * 0.3), 0.75, i)
			"metalurgia":
				s(n, Vector3(1.6, 0.25, 0.8), yard + Vector3(0, 0.15, 0), "4b5468")
				for i: int in 4:
					s(n, Vector3(0.6, 0.18, 0.28), yard + Vector3(-0.35 + (i % 2) * 0.7, 0.4 + (i / 2) * 0.19, 0), "d9782f")
			"electronica":
				for i: int in 3:
					roll(n, 0.34, 0.16, yard + Vector3(-0.5 + i * 0.5, 0.34, 0), ["ffd21f", "4ac8ff", "ff9f1c"][i], true)
			"tecnologia":
				s(n, Vector3(1.7, 0.55, 0.7), yard, "8fabd8")
				Kit.m3("p_dron", n, yard + Vector3(-0.35, 0.55, 0), 1.0, 0.3)
				Kit.m3("p_movil", n, yard + Vector3(0.45, 0.55, 0), 0.8, 0.2)
		return
	if level >= 4:
		var q := Vector3(-1.9, 0.1, front)
		match id:
			"limpieza":
				c(n, 0.62, 1.0, q, "f4f7fb", -1.0, 20)
				c(n, 0.52, 0.06, q + Vector3(0, 1.0, 0), "7fe0c8", -1.0, 20)
				s(n, Vector3(0.1, 1.5, 0.1), q + Vector3(0.7, 0, 0), "8d98b8")
				s(n, Vector3(0.9, 0.1, 0.1), q + Vector3(0.3, 1.45, 0), "8d98b8")
				FactoryLevels._tag(n, "JABÓN", q + Vector3(0, 0.6, 0.7), Color("1f8f84"))
			"papeleria":
				s(n, Vector3(2.4, 0.8, 0.9), q, "6f7f9f")
				for i: int in 4:
					roll(n, 0.24, 0.95, q + Vector3(-0.85 + i * 0.57, 0.98, 0), ["12a0ef", "ee2f86", "ffd21f", "2b3352"][i])
				FactoryLevels._tag(n, "IMPRENTA", q + Vector3(0, 0.45, 0.5), Color("b98200"))
			"textil":
				s(n, Vector3(2.1, 0.5, 0.9), q, "a8683a")
				for x: float in [-0.95, 0.95]:
					s(n, Vector3(0.12, 1.5, 0.9), q + Vector3(x, 0, 0), "c98f63")
				for i: int in 9:
					s(n, Vector3(0.07, 1.0, 0.02), q + Vector3(-0.72 + i * 0.18, 0.5, 0.2), ["ff5f8f", "ffffff", "4aa8ff"][i % 3])
				FactoryLevels._tag(n, "TELAR", q + Vector3(0, 0.3, 0.5), Color("b03a72"))
			"quimica":
				ball(n, 0.66, q + Vector3(0, 0.85, 0), Color("ff9f1c"))
				c(n, 0.55, 0.3, q, "5a6b92")
				c(n, 0.13, 0.6, q + Vector3(0, 1.4, 0), "c9d1e2")
				FactoryLevels._tag(n, "REACTOR 2", q + Vector3(0, 0.35, 0.7), Color("5b34b0"))
			"metalurgia":
				c(n, 0.62, 1.1, q, "5d6679", 0.55, 18)
				hot(c(n, 0.46, 0.06, q + Vector3(0, 1.1, 0), "ffb020", -1.0, 18))
				for i: int in 3:
					c(n, 0.07, 0.9, q + Vector3(cos(i * 2.1) * 0.25, 1.1, sin(i * 2.1) * 0.25), "2b3352")
				FactoryLevels._tag(n, "HORNO", q + Vector3(0, 0.55, 0.7), Color("b8421c"))
			"electronica":
				var g := s(n, Vector3(2.2, 1.3, 1.1), q, "ffffff")
				g.material_override = WorkScreen.glass(Color(0.8, 1.0, 0.95, 0.5))
				s(n, Vector3(2.3, 0.1, 1.2), q + Vector3(0, 1.3, 0), "ffffff")
				Kit.m3("arm_green", n, q, 0.35, 0.4)
				FactoryLevels._tag(n, "SALA LIMPIA", q + Vector3(0, 0.5, 0.6), Color("1f8f4e"))
			"tecnologia":
				for i: int in 2:
					var o: Vector3 = q + Vector3(-0.6 + i * 1.2, 0, 0)
					s(n, Vector3(0.95, 0.12, 0.8), o, "2b3352")
					for x: float in [-0.42, 0.42]:
						s(n, Vector3(0.08, 1.1, 0.08), o + Vector3(x, 0.1, -0.3), "8d98b8")
					s(n, Vector3(0.95, 0.12, 0.1), o + Vector3(0, 0.9, -0.3), "ff9f1c")
					Kit.m3(["p_robot", "p_aspirador"][i], n, o + Vector3(0, 0.12, 0.05), 0.75, 0.2)
				FactoryLevels._tag(n, "PROTOTIPOS", q + Vector3(0, 0.3, 0.55), Color("1f4fa3"))
	if level >= 5:
		var q := Vector3(0.5, 0.1, front)
		s(n, Vector3(1.6, 0.55, 0.8), q, "4b5468")
		s(n, Vector3(1.62, 0.12, 0.82), q + Vector3(0, 0.4, 0), acc.to_html(false))
		Kit.m3(str(DECOR[id]), n, q + Vector3(-0.45, 0.55, 0), 0.8, 0.3)
		Kit.m3(str(Catalog.product(4, id)["model"]), n, q + Vector3(0.4, 0.55, 0), 0.8, 0.3)
	if level >= 7 and id == "textil":
		var q := Vector3(0.2, 0.1, d / 2.0 + 2.0)
		s(n, Vector3(2.2, 1.2, 0.9), q, "fff0f6")
		Build._awning(n, q.x, q.z + 0.45, 2.4, Color("e0528f"), Color.WHITE)
		Kit.m3("p_abrigo", n, q + Vector3(-0.6, 0.25, 0.5), 0.9)
		Kit.m3("p_camiseta", n, q + Vector3(0.6, 0.35, 0.5), 0.9)
	if level >= 8:
		match id:
			"limpieza", "quimica":
				c(n, 0.95, 0.22, Vector3(-w / 2.0 - 0.3, 0.05, 0.9), "c3cad9", -1.0, 22)
				c(n, 0.82, 0.04, Vector3(-w / 2.0 - 0.3, 0.27, 0.9), "4ac8ff", -1.0, 22)
			"metalurgia", "electronica":
				Kit.m3("scrap", n, Vector3(-w / 2.0 - 0.3, 0.05, 0.9), 1.3, 0.5)
			_:
				Kit.m3("station_green", n, Vector3(-w / 2.0 - 0.3, 0.05, 0.9), 0.5, 0.4)


# ---------------------------------------------------------------- interior
static func machines(root: Node3D, id: String) -> void:
	var col: String = str(Catalog.factory_type(id)["color"])
	Kit.box3(root, Vector3(2.6, 1.3, 1.3), Vector3(-3.0, 1.2, 1.6), Color(Color(col).lightened(0.45), 0.6), true)
	Kit.m3("station_yellow" if id in ["papeleria", "metalurgia"] else "station_blue", root, Vector3(-6.6, 0, 1.6), 1.0, 0.0)
	match id:
		"limpieza":
			for i: int in 3:
				c(root, 0.62, 1.9, Vector3(-8.8 + i * 1.9, 0, 5.5), ["2f8cff", "ffd21f", "ff9fc6"][i])
				c(root, 0.64, 0.2, Vector3(-8.8 + i * 1.9, 1.9, 5.5), "ffffff", 0.3)
			c(root, 0.85, 1.0, Vector3(-3.0, 0, 5.3), "f4f7fb")
			c(root, 0.74, 0.06, Vector3(-3.0, 1.0, 5.3), "36c9b9")
		"papeleria":
			for i: int in 3:
				roll(root, 0.62, 1.4, Vector3(-9.0 + i * 1.5, 0.62, 5.5), "fffaf0")
			s(root, Vector3(3.4, 1.0, 1.4), Vector3(-3.8, 0, 5.3), "6f7f9f")
			for i: int in 4:
				roll(root, 0.32, 1.45, Vector3(-5.0 + i * 0.8, 1.25, 5.3), ["12a0ef", "ee2f86", "ffd21f", "2b3352"][i])
		"textil":
			for i: int in 5:
				roll(root, 0.32, 1.8, Vector3(-9.4 + (i % 3) * 0.7, 0.34 + (i / 3) * 0.6, 5.5), ["4aa8ff", "ff5f8f", "ffd21f", "8b5fd6", "3fcf5e"][i])
			for i: int in 2:
				var q := Vector3(-6.0 + i * 2.6, 0, 5.2)
				s(root, Vector3(2.0, 0.85, 1.1), q, "c98f63")
				s(root, Vector3(1.1, 0.22, 0.32), q + Vector3(0.1, 1.35, 0), "fff8ec")
				s(root, Vector3(0.32, 0.55, 0.32), q + Vector3(0.6, 0.85, 0), "fff8ec")
				s(root, Vector3(0.9, 0.05, 0.8), q + Vector3(-0.4, 0.86, 0), ["ff8fb3", "4aa8ff"][i])
		"quimica":
			for i: int in 2:
				ball(root, 0.95, Vector3(-8.4 + i * 2.6, 1.35, 5.4), Color(["9a6bf0", "ff9f1c"][i]))
				c(root, 0.75, 0.5, Vector3(-8.4 + i * 2.6, 0, 5.4), "5a6b92")
				c(root, 0.15, 0.9, Vector3(-8.4 + i * 2.6, 2.2, 5.4), "c9d1e2")
			roll(root, 0.12, 2.6, Vector3(-7.1, 1.4, 5.4), "3fcf5e", true)
			for i: int in 3:
				Kit.m3("barrel", root, Vector3(-3.4 + (i % 2) * 0.8, 0, 5.2 + (i / 2) * 0.8), 1.0, i)
		"metalurgia":
			c(root, 1.1, 1.9, Vector3(-8.2, 0, 5.4), "4b5468", 0.85, 22)
			hot(c(root, 0.78, 0.08, Vector3(-8.2, 1.9, 5.4), "ffb020", -1.0, 22))
			s(root, Vector3(1.0, 0.6, 0.06), Vector3(-8.2, 0.4, 6.5), "ff9a2a")
			for i: int in 6:
				s(root, Vector3(0.95, 0.26, 0.4), Vector3(-5.4 + (i % 2) * 1.0, (i / 2) * 0.27, 5.4), "d9782f" if i % 2 == 0 else "b8c2d6")
			c(root, 0.4, 0.6, Vector3(-2.9, 0, 5.3), "8a5a2b")
			s(root, Vector3(1.2, 0.3, 0.5), Vector3(-2.9, 0.6, 5.3), "8d98b8")
		"electronica":
			for i: int in 2:
				var q := Vector3(-8.0 + i * 3.4, 0, 5.3)
				s(root, Vector3(2.8, 0.85, 1.2), q, "7fbf98")
				Kit.m3("p_placa", root, q + Vector3(-0.7, 0.86, 0), 1.3, 0.2)
				Kit.m3("p_chip", root, q + Vector3(0.6, 0.86, 0), 0.9, 0.4)
				Kit.m3("arm_green", root, q + Vector3(1.9, 0, 0), 0.7, 0.6)
		"tecnologia":
			for i: int in 2:
				var q := Vector3(-8.0 + i * 3.4, 0, 5.3)
				s(root, Vector3(2.8, 0.85, 1.2), q, "8fabd8")
				s(root, Vector3(2.8, 0.05, 0.12), q + Vector3(0, 0.6, 0.62), "7ff0ff")
			Kit.m3("p_dron", root, Vector3(-8.0, 0.9, 5.3), 2.0, 0.4)
			Kit.m3("p_robot", root, Vector3(-4.6, 0.9, 5.3), 1.6, 0.2)
			Kit.m3("arm_blue", root, Vector3(-6.3, 0, 5.3), 0.8, 0.5)


## Puesto de acabado sobre la cinta.
static func finish(dyn: Node3D, id: String) -> void:
	var at := Vector3(0, 0, 1.6)
	var col: String = str(Catalog.factory_type(id)["color"])
	for x: float in [-1.0, 1.0]:
		s(dyn, Vector3(0.16, 2.2, 1.6), at + Vector3(x, 0, 0), "8d98b8")
	s(dyn, Vector3(2.3, 0.3, 1.7), at + Vector3(0, 2.2, 0), col)
	match id:
		"limpieza", "metalurgia":
			c(dyn, 0.14, 0.7, at + Vector3(0, 1.6, 0), "c9d1e2")
			s(dyn, Vector3(0.9, 0.35, 0.9), at + Vector3(0, 1.3, 0), "ef3b4a" if id == "limpieza" else "4b5468")
		"papeleria":
			s(dyn, Vector3(1.7, 0.5, 0.08), at + Vector3(0, 1.4, 0), "dfe6f0")
		"textil":
			roll(dyn, 0.3, 1.8, at + Vector3(0, 1.7, 0), "ff8fb3", true)
		"quimica":
			c(dyn, 0.3, 0.6, at + Vector3(0, 1.5, 0), "4aa8ff", 0.12)
		_:
			Kit.m3("arm_yellow", dyn, at + Vector3(0, 2.5, 0), 0.5, 0.4)
