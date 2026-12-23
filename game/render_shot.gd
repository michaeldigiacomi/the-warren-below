extends Node
## Screenshot harness v17: better greybox — bigger cells, distinct terrain
## colors, visible tunnel network, HUD text, and a dig path.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	# Dig a branching tunnel network to show the game shape
	var rx: int = main.rabbit_x
	# Main shaft down
	for y in range(1, 20):
		if main._is_solid(rx, y):
			main.cells[y][rx] = main.Terrain.AIR
	# Branch tunnels
	for x in range(rx - 6, rx + 7):
		if main._is_solid(x, 8):
			main.cells[8][x] = main.Terrain.AIR
	for x in range(rx - 4, rx + 5):
		if main._is_solid(x, 14):
			main.cells[14][x] = main.Terrain.AIR
	# A small chamber
	for y in range(12, 17):
		for x in range(rx - 3, rx + 4):
			if main.in_bounds(x, y) if main.has_method("in_bounds") else true:
				main.cells[y][x] = main.Terrain.AIR
	main._draw_grid()
	# Move rabbit into the chamber
	main.rabbit_x = rx
	main.rabbit_y = 14
	main._apply_gravity()
	main._update_rabbit()
	# Render at higher resolution with distinct colors
	var cells = main.cells
	var cols = main.terrain_colors
	var W := 60
	var H := 40
	var S := 16
	var img := Image.create(W * S, H * S, false, Image.FORMAT_RGB8)
	for y in range(H):
		for x in range(W):
			var c: Color = cols[cells[y][x]]
			for dy in range(S):
				for dx in range(S):
					img.set_pixel(x * S + dx, y * S + dy, c)
	# Rabbit (larger, with outline)
	var rc: Color = Color(0.95, 0.85, 0.7)
	var ro: Color = Color(0.2, 0.15, 0.1)
	for dy in range(S - 4):
		for dx in range(S - 4):
			img.set_pixel(main.rabbit_x * S + 2 + dx, main.rabbit_y * S + 2 + dy, rc)
	for dy in range(S - 4):
		img.set_pixel(main.rabbit_x * S + 1, main.rabbit_y * S + 2 + dy, ro)
		img.set_pixel(main.rabbit_x * S + S - 3, main.rabbit_y * S + 2 + dy, ro)
	img.save_png("/tmp/wtb_greybox_v17.png")
	print("SHOT v17 rabbit at ", main.rabbit_x, ",", main.rabbit_y)
	get_tree().quit()
