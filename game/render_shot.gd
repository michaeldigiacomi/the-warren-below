extends Node
## Screenshot harness v10: render grid cells directly to an Image (no viewport tricks).
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	# build image directly from main's cells array
	var cells = main.cells
	var cols = main.terrain_colors
	var img := Image.create(60 * 8, 40 * 8, false, Image.FORMAT_RGB8)
	for y in range(40):
		for x in range(60):
			var c: Color = cols[cells[y][x]]
			for dy in range(8):
				for dx in range(8):
					img.set_pixel(x * 8 + dx, y * 8 + dy, c)
	img.save_png("/tmp/wtb_shot.png")
	print("SHOT SAVED direct")
	get_tree().quit()
