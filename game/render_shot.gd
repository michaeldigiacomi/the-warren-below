extends Node
## Screenshot harness v21: lighting pass — lantern glow, background, grass surface.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.8).timeout
	# Dig a shaft and place a lantern to show the light
	var rx: int = main.rabbit_x
	for y in range(1, 14):
		if main._is_solid(rx, y):
			main.cells[y][rx] = main.Terrain.AIR
	main.scrap = 10
	main.place_deployable(main.Deployable.LANTERN, rx, 6)
	main.place_deployable(main.Deployable.SHORING, rx, 10)
	main.rabbit_x = rx
	main.rabbit_y = 8
	main._apply_gravity()
	main._update_rabbit()
	main._draw_grid()
	await get_tree().create_timer(0.5).timeout
	var img: Image = main.get_viewport().get_texture().get_image()
	img.save_png("/tmp/wtb_v21.png")
	print("SHOT v21 captured ", img.get_width(), "x", img.get_height())
	get_tree().quit()
