extends Node
## Screenshot harness v12: render grid + rabbit + surge line + HUD text.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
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
	# surge line marker
	var line_y: int = main.surge_line_y
	if line_y < H:
		for x in range(W):
			for dy in range(2):
				img.set_pixel(x * S, (line_y + dy) * S, Color(1, 0.3, 0.3))
	# rabbit
	var rc: Color = Color(0.95, 0.85, 0.7)
	for dy in range(S - 2):
		for dx in range(S - 2):
			img.set_pixel(main.rabbit_x * S + 1 + dx, main.rabbit_y * S + 1 + dy, rc)
	img.save_png("/tmp/wtb_shot.png")
	print("SHOT SAVED v12 surge_line=", line_y)
	get_tree().quit()
