extends Node
## Lámina de aspectos de las fábricas por nivel (Taller, Fábrica, Industria, Automatizada).
## Renderiza cada casilla por separado; tools/compose_tiers.py monta la lámina.

const OUT: String = "res://test_output/niveles/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Kit.world(self, Color("cfeaff"), Color("eef4ff"))
	for c: Node in get_children():
		if c is WorldEnvironment:
			(c as WorldEnvironment).environment.glow_enabled = false
	var cam := Build.ortho_camera(self, Vector3(0, 1.2, 0.4), 12.5, 30.0, 40.0)
	for id: String in ["alimentacion", "golosinas", "jugueteria"]:
		for lv: int in [1, 3, 5, 6]:
			var cell := Node3D.new()
			add_child(cell)
			Build.slab(cell, Vector3(30.0, 0.2, 30.0), Vector3(0, -0.2, 0), Color("8fd46f"))
			Build.slab(cell, Vector3(8.4, 0.06, 6.4), Vector3(0, -0.04, 0), Color("dfe3ea"))
			Build.slab(cell, Vector3(30.0, 0.07, 2.0), Vector3(0, -0.04, 4.4), Color("6b7186"))
			Build.building(cell, id, 8.0, 6.0, lv)
			for i: int in 6:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "%s_%d.png" % [id, lv]))
			cell.queue_free()
			await get_tree().process_frame
	print("NIVELES OK")
	get_tree().quit()
