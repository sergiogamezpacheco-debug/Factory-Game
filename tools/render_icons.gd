extends Node
## Genera assets/icons/*.png: miniaturas de cada modelo (m_*) y dibujo de cada edificio (b_*).
## Uso: xvfb-run godot --rendering-driver opengl3 res://tools/render_icons.tscn

const MODEL_PX: float = 96.0
const BUILD_PX: float = 192.0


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
