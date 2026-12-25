extends Control
func _ready() -> void:
	var bg := ColorRect.new(); bg.color = Color("cfe4f7"); bg.size = Vector2(720, 1280); add_child(bg)
	var l: Array = Array(OS.get_cmdline_user_args())
	for i: int in l.size():
		var t := Kit.thumb_live(l[i], 176, 0.4, 25.0); t.position = Vector2(4 + (i % 4) * 179, 4 + (i / 4) * 180); t.size = Vector2(176, 176); add_child(t)
	for i: int in 6: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/prev.png"); get_tree().quit()
