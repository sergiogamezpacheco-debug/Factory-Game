extends Node
## Genera assets/icons/*.png: miniaturas de cada modelo (m_*), dibujo de cada edificio (b_*), edificio
## en cada nivel (n_*) y personajes y adornos en grande (p_*). SF_ICONS=n o p genera solo ese grupo.
## Uso: xvfb-run godot --rendering-driver opengl3 res://tools/render_icons.tscn

const MODEL_PX: float = 96.0
const BUILD_PX: float = 192.0
const LEVEL_PX: float = 160.0
const PORTRAIT_PX: float = 200.0


func _ready() -> void:
	var dir: String = ProjectSettings.globalize_path("res://assets/icons/")
	DirAccess.make_dir_recursive_absolute(dir)
	var jobs: Array = []
	for fn: String in DirAccess.get_files_at("res://assets/models/v2/"):
		if fn.ends_with(".glb"):
			jobs.append(["m_" + fn.get_basename(), Kit.thumb_live(fn.get_basename(), MODEL_PX)])
	var cell: float = float(Catalog.data()["map"]["cell"])
	var ids: Array[String] = []
	for t: Dictionary in Catalog.data()["factory_types"]:
		ids.append(str(t["id"]))
	for t: Dictionary in Catalog.data()["infra"]:
		ids.append(str(t["id"]))
	for id: String in ids:
		jobs.append(["b_" + id, Kit.thumb_build(func(root: Node3D) -> void: Build.picture_scene(root, id, cell), BUILD_PX, -0.7, 34.0)])
	_levels(jobs)
	_portraits(jobs)
	var only: String = OS.get_environment("SF_ICONS")
	if only != "":
		jobs = jobs.filter(func(j: Array) -> bool: return str(j[0]).begins_with(only + "_"))
	var n: int = 0
	for i: int in range(0, jobs.size(), 12):
		var batch: Array = jobs.slice(i, i + 12)
		for j: Array in batch:
			add_child(j[1])
		for k: int in 4:
			await RenderingServer.frame_post_draw
		for j: Array in batch:
			var tr: TextureRect = j[1]
			var img: Image = tr.texture.get_image()
			img.convert(Image.FORMAT_RGBA8)
			img.save_png(dir + str(j[0]) + ".png")
			n += 1
			tr.queue_free()
	print("ICONOS ", n)
	get_tree().quit()


## Cada edificio con nivel, tal como se ve en el mapa.
func _levels(jobs: Array) -> void:
	var c := Company.create()
	c.coins = 900000000
	c.level = 60
	c.unlock_all = true
	var world := MapWorld.new()
	world.company = c
	var kinds: Array[String] = ["ayuntamiento"]
	for l: String in ["factory_types", "infra"]:
		for t: Dictionary in Catalog.data()[l]:
			if not kinds.has(str(t["id"])):
				kinds.append(str(t["id"]))
	for id: String in kinds:
		var free: Array = c.free_plots_for(id)
		if free.is_empty():
			continue
		var b: Dictionary = c.place(id, c.plot_rect(free[0]).position)
		if b.is_empty():
			continue
		c.buildings.erase(b)
		if id == "ayuntamiento":
			c.buildings.append(b)
		for k: String in ["factory", "cafe", "hall", "school", "fire", "rail", "port", "recycle"]:
			if not b.has(k):
				continue
			for lv: int in range(1, int({"factory": 10, "cafe": 5, "hall": 5, "rail": 5, "recycle": 5}.get(k, 3)) + 1):
				var bd: Dictionary = b.duplicate(true)
				bd[k]["level"] = lv
				jobs.append(["n_%s_%d" % [id, lv], Kit.thumb_build(func(root: Node3D) -> void:
					var nd: Node3D = world.draw_building(root, bd)
					nd.position = Vector3.ZERO
					nd.rotation = Vector3.ZERO
					for lb: Node in nd.find_children("*", "Label3D", true, false):
						(lb as Label3D).visible = k != "port", LEVEL_PX, -0.6, 36.0, 0.95)])


func _portraits(jobs: Array) -> void:
	var list: Array[String] = []
	for p: Dictionary in (Catalog.data()["cast"] as Dictionary).values():
		list.append_array([str(p["model"]), str(p["model"]) + "_cheer"])
	for s: Dictionary in Catalog.data()["season_pass"]["seasons"]:
		list.append_array([str(s["hero"]), str(s["hero2"])])
	for k: String in Splash.LOOKS:
		list.append_array([str(Splash.LOOKS[k][2]), str(Splash.LOOKS[k][3])])
	list.append_array(["c_carmen_cheer", "c_paco_cheer"])
	var seen: Dictionary = {}
	for m: String in list:
		if not seen.has(m) and ResourceLoader.exists("res://assets/models/v2/%s.glb" % m):
			seen[m] = true
			jobs.append(["p_" + m, Kit.thumb_live(m, PORTRAIT_PX, 0.28, 9.0, 1.05)])
