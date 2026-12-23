extends Node
## GUI capture harness: runs the real scene in windowed mode and grabs the
## actual viewport texture (the headless path can't do this — null texture).
## Used to show the real game render, not a synthetic cell drawing.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	# Let the scene build, textures load, and a few frames render
	await get_tree().create_timer(1.5).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	var vp := get_viewport()
	var img: Image = vp.get_texture().get_image()
	if img == null:
		print("GUI CAPTURE FAILED: null viewport image")
		get_tree().quit(1)
		return
	img.save_png("/tmp/wtb_gui_render.png")
	print("GUI CAPTURE saved /tmp/wtb_gui_render.png ", img.get_width(), "x", img.get_height())
	get_tree().quit()