extends Node
## Screenshot harness v15: simulate ~28s (surge mid-rise) and render the half-flooded hill.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	# calm(20s) + stirring(10s) = 30s, then a few seconds of surge rise
	for _i in range(310):
		main._process(0.1)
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
	img.save_png("/tmp/wtb_shot.png")
	print("SHOT v15 surge_line=", line_y, " phase=", main.surge_phase)
	get_tree().quit()
