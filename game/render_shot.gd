extends Node
## Screenshot harness: dig, descend, then drive the surge to mid-rise.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	# Dig a shaft straight down
	var rx: int = main.rabbit_x
	for y in range(1, 16):
		if main._is_solid(rx, y):
			var t: int = main.cells[y][rx]
			if t == main.Terrain.CRYSTAL:
				main.loot += 3
			elif t == main.Terrain.ROCK or t == main.Terrain.SOIL or t == main.Terrain.CLAY:
				main.scrap += 1
			main.cells[y][rx] = main.Terrain.AIR
	main._draw_grid()
	# Move the rabbit down the shaft
	for y in range(1, 16):
		if main._is_open(rx, y):
			main.rabbit_x = rx
			main.rabbit_y = y
			main._apply_gravity()
	main._update_rabbit()
	# Drive the surge: calm(20s) -> stirring(10s) -> surge rise
	main.surge_timer = 25.0  # skip calm
	main._step_surge(0.1)     # -> stirring
	main.surge_timer = 15.0  # skip stirring
	main._step_surge(0.1)     # -> surge
	# Rise the line ~10 cells
	for _i in range(6):
		main._step_surge(1.0)
	var cells = main.cells
	var cols = main.terrain_colors
	var W := 60
	var H := 40
	var S := 10
	var img := Image.create(W * S, H * S, false, Image.FORMAT_RGB8)
	for y in range(H):
		for x in range(W):
			var c: Color = cols[cells[y][x]]
			for dy in range(S):
				for dx in range(S):
					img.set_pixel(x * S + dx, y * S + dy, c)
	var line_y: int = main.surge_line_y
	if line_y < H:
		for x in range(W):
			for dy in range(2):
				img.set_pixel(x * S, (line_y + dy) * S, Color(1, 0.3, 0.3))
	var rc: Color = Color(0.95, 0.85, 0.7)
	for dy in range(S - 2):
		for dx in range(S - 2):
			img.set_pixel(main.rabbit_x * S + 1 + dx, main.rabbit_y * S + 1 + dy, rc)
	img.save_png("/tmp/wtb_run.png")
	print("SHOT line=", line_y, " phase=", main.surge_phase, " rabbit_y=", main.rabbit_y, " scrap=", main.scrap)
	get_tree().quit()
