extends Node
## Screenshot harness v19: art pass — real sprites via the game scene.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.8).timeout
	# Dig a shaft and place deployables so sprites show
	var rx: int = main.rabbit_x
	for y in range(1, 16):
		if main._is_solid(rx, y):
			main.cells[y][rx] = main.Terrain.AIR
	main.scrap = 20
	main.place_deployable(main.Deployable.SHORING, rx, 5)
	main.place_deployable(main.Deployable.LANTERN, rx, 10)
	main.rabbit_x = rx
	main.rabbit_y = 12
	main._apply_gravity()
	main._update_rabbit()
	main._draw_grid()
	await get_tree().create_timer(0.3).timeout
	# Capture the viewport
	var img: Image = main.get_viewport().get_texture().get_image()
	img.save_png("/tmp/wtb_v19.png")
	print("SHOT v19 captured viewport ", img.get_width(), "x", img.get_height())
	get_tree().quit()
