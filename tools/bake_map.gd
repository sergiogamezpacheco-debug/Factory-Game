extends Node
## Hornea el escenario fijo del mapa (MapScenery) en assets/maps/mapa.scn con las mallas fusionadas.
## Uso: xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy res://tools/bake_map.tscn
## Repetir cada vez que cambie el mapa en data/economy.json o el dibujo de MapScenery/SiteArt.


func _ready() -> void:
	var t0: int = Time.get_ticks_msec()
	var raw: Node3D = MapScenery.new().build()
	add_child(raw)
	var nodes: int = raw.find_children("*", "", true, false).size()
	var baked: Node3D = MeshBaker.bake(raw)
	raw.queue_free()
	_own(baked, baked)
	var ps := PackedScene.new()
	var err: int = ps.pack(baked)
	var path: String = MapScenery.BAKED
	err = maxi(err, ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS))
	var verts: int = 0
	for c: Node in baked.get_children():
		if c is MeshInstance3D and str(c.name).begins_with("Chunk_"):
			verts += ((c as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0) if ((c as MeshInstance3D).mesh as ArrayMesh).get_surface_count() > 0 else 0
	print("BAKE %s: %d nodos -> %d nodos, %d vértices, %d ms (error %d)" % [path, nodes, baked.get_child_count(), verts, Time.get_ticks_msec() - t0, err])
	baked.free()
	# Parcelas vacías y seto: una malla por tamaño
	var sizes: Dictionary = {}
	for pl: Dictionary in Catalog.data()["map"]["plots"]:
		var r: Array = pl["r"]
		sizes[Vector2i(int(r[3]), int(r[2])) if str(pl.get("face", "s")) in ["e", "w"] else Vector2i(int(r[2]), int(r[3]))] = true
	for s: Vector2i in sizes:
		_save(MapScenery.build_lot(s), MapScenery.LOTS % [s.x, s.y])
	_save(MapScenery.build_hedge(8), MapScenery.HEDGE % 8)
	# Casas del barrio: cinco alturas, solar vacío y tres variantes
	for t: int in 6:
		for v: int in HoodArt.LOOKS:
			_save(HoodArt.build_home(t, v), HoodArt.HOME % [t, v])
	get_tree().quit()


func _save(src: Node3D, path: String) -> void:
	add_child(src)
	var n: Node3D = MeshBaker.bake(src)
	src.queue_free()
	_own(n, n)
	var ps := PackedScene.new()
	print("BAKE %s (error %d)" % [path, maxi(ps.pack(n), ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS))])
	n.free()


func _own(n: Node, owner_node: Node) -> void:
	for c: Node in n.get_children():
		c.owner = owner_node
		if c.scene_file_path == "":
			_own(c, owner_node)
