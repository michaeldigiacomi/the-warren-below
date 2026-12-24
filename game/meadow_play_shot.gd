extends Node
## Shows Pip standing on the barrel floor inside the painting.
func _ready() -> void:
	var play: Node = load("res://meadow_play.tscn").instantiate()
	add_child(play)
	await get_tree().process_frame
	play.call("stand_at", "barrels")
	await get_tree().create_timer(0.4).timeout
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		print("PLAY SHOT FAILED")
		get_tree().quit(1)
		return
	img.save_png("/tmp/wtb_play.png")
	print("PLAY SHOT saved")
	get_tree().quit()
