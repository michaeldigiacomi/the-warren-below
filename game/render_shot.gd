extends Node
## Screenshot harness v22: digging juice — dirt burst particles + shake.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.8).timeout
	# Dig a shaft and trigger dirt bursts
	var rx: int = main.rabbit_x
	for y in range(1, 10):
		if main._is_solid(rx, y):
			main._spawn_dirt_burst(rx, y)
	main.rabbit_x = rx
	main.rabbit_y = 6
	main._apply_gravity()
	main._update_rabbit()
	main._shake(4.0)
	await get_tree().create_timer(0.3).timeout
	var img: Image = main.get_viewport().get_texture().get_image()
	img.save_png("/tmp/wtb_v22.png")
	print("SHOT v22 captured ", img.get_width(), "x", img.get_height())
	get_tree().quit()
