extends Node
## Screenshot harness v23: draw cells directly to an Image.
## Headless-safe: never touches the viewport texture (which is null under
## --headless), so this always produces a real PNG for verification.
const CELL := 24

func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	# Let a few frames pass so textures/layers settle
	await get_tree().create_timer(0.3).timeout
	var img := Image.create(main.WIDTH * CELL, main.HEIGHT * CELL, false, Image.FORMAT_RGB8)
	img.fill(Color(0.05, 0.08, 0.06))
	for y in range(main.HEIGHT):
		for x in range(main.WIDTH):
			var t: int = main.cells[y][x]
			var c := _cell_color(main, t, x, y)
			for dy in range(CELL):
				for dx in range(CELL):
					img.set_pixel(x * CELL + dx, y * CELL + dy, c)
	# mark deployables
	for d in main.deployables:
		var dc := Color(0.9, 0.75, 0.3) if not d.damaged else Color(0.5, 0.4, 0.2)
		for dy in range(CELL):
			for dx in range(CELL):
				img.set_pixel(d.x * CELL + dx, d.y * CELL + dy, dc)
	# mark the rabbit
	var rc := Color(0.95, 0.95, 0.9)
	for dy in range(CELL):
		for dx in range(CELL):
			img.set_pixel(main.rabbit_x * CELL + dx, main.rabbit_y * CELL + dy, rc)
	img.save_png("/tmp/wtb_v23.png")
	print("SHOT v23 captured ", img.get_width(), "x", img.get_height())
	get_tree().quit()

func _cell_color(main: Node, t: int, x: int, y: int) -> Color:
	# Terrain enum: AIR, SOIL, CLAY, ROCK, ROOTMAT, MUD, CRYSTAL, WATER, RUBBLE
	match t:
		0: return Color(0.05, 0.08, 0.06)  # AIR
		1: return Color(0.35, 0.26, 0.18)  # SOIL
		2: return Color(0.45, 0.33, 0.24)  # CLAY
		3: return Color(0.30, 0.30, 0.34)  # ROCK
		4: return Color(0.25, 0.40, 0.20)  # ROOTMAT
		5: return Color(0.30, 0.24, 0.16)  # MUD
		6: return Color(0.55, 0.75, 0.95)  # CRYSTAL
		7: return Color(0.20, 0.45, 0.70)  # WATER
		8: return Color(0.40, 0.38, 0.36)  # RUBBLE
		_: return Color.MAGENTA