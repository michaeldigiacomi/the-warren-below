extends Node
## Screenshot harness v20: beautiful sprites + deployables + charms + lantern glow.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.8).timeout
	# Dig a rich tunnel network
	var rx: int = main.rabbit_x
	for y in range(1, 18):
		if main._is_solid(rx, y):
			main.cells[y][rx] = main.Terrain.AIR
	for x in range(rx - 8, rx + 9):
		if main._is_solid(x, 6):
			main.cells[6][x] = main.Terrain.AIR
	for x in range(rx - 5, rx + 6):
		if main._is_solid(x, 12):
			main.cells[12][x] = main.Terrain.AIR
	# Place deployables
	main.scrap = 30
	main.place_deployable(main.Deployable.SHORING, rx, 4)
	main.place_deployable(main.Deployable.LANTERN, rx, 8)
	main.place_deployable(main.Deployable.LADDER, rx - 3, 12)
	main.place_deployable(main.Deployable.SLUICE, rx + 3, 6)
	# Add charms
	main.add_charm(main.SurgeElement.EMBER)
	main.add_charm(main.SurgeElement.AIR)
	main.rabbit_x = rx
	main.rabbit_y = 10
	main._apply_gravity()
	main._update_rabbit()
	main._draw_grid()
	await get_tree().create_timer(0.4).timeout
	var img: Image = main.get_viewport().get_texture().get_image()
	img.save_png("/tmp/wtb_v20.png")
	print("SHOT v20 captured ", img.get_width(), "x", img.get_height())
	get_tree().quit()
