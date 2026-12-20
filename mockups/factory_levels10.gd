extends Node
## Lámina de la propuesta de 10 niveles: Alimentación del 1 al 10 y el nivel 10 de las tres fábricas.
const OUT: String = "res://test_output/niveles10/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Kit.world(self, Color("cfeaff"), Color("c9d3e6"))
	for c: Node in get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.glow_enabled = false
	Build.ortho_camera(self, Vector3(0, 1.6, 0.6), 15.0, 30.0, 38.0)
	var jobs: Array = []
	for lv: int in range(1, 11):
		jobs.append(["alimentacion", lv])
	jobs.append(["golosinas", 10])
	jobs.append(["jugueteria", 10])
	for j: Array in jobs:
		var cell := Node3D.new()
		add_child(cell)
		Build.slab(cell, Vector3(40.0, 0.2, 40.0), Vector3(0, -0.2, 0), Color("8fd46f"))
		Build.slab(cell, Vector3(10.0, 0.06, 8.0), Vector3(0, -0.04, 0), Color("cfd4dd"))
		Build.slab(cell, Vector3(40.0, 0.07, 4.0), Vector3(0, -0.04, 6.0), Color("6b7186"))
		var b := Node3D.new()
		cell.add_child(b)
		b.position = Vector3(0, 0.08, -0.7)
		FactoryLevels.model(b, str(j[0]), 8.0, 6.0, int(j[1]))
		for i: int in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "%s_%d.png" % [j[0], j[1]]))
		cell.queue_free()
		await get_tree().process_frame
	print("NIVELES10 OK")
	get_tree().quit()
