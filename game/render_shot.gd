extends Node
## Screenshot harness v18: gameplay depth — charms, deployables, all 4 surges.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.5).timeout
	# Dig a shaft and place deployables
	var rx: int = main.rabbit_x
	for y in range(1, 16):
		if main._is_solid(rx, y):
			main.cells[y][rx] = main.Terrain.AIR
	main.scrap = 20
	# place a shoring beam and a lantern
	main.place_deployable(main.Deployable.SHORING, rx, 5)
	main.place_deployable(main.Deployable.LANTERN, rx, 10)
	# add charms
	main.add_charm(main.SurgeElement.EMBER)
	main.add_charm(main.SurgeElement.AIR)
	# move rabbit down
	main.rabbit_x = rx
	main.rabbit_y = 12
	main._apply_gravity()
	main._update_rabbit()
	# set surge to EARTH (quake) to show a different element
	main.surge_element = main.SurgeElement.EARTH
	main.surge_timer = 25.0
	main._step_surge(0.1)  # -> stirring
	main.surge_timer = 15.0
	main._step_surge(0.1)  # -> surge
	for _i in range(6):
		main._step_surge(1.0)
	# render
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
	# deployables
	for d in main.deployables:
		var dc: Color = main.deployable_colors[d.kind]
		for dy in range(S):
			for dx in range(S):
				img.set_pixel(d.x * S + dx, d.y * S + dy, dc)
	# surge line
	var line_y: int = main.surge_line_y
	if line_y < H:
		for x in range(W):
			for dy in range(2):
				img.set_pixel(x * S, (line_y + dy) * S, Color(1, 0.3, 0.3))
	# rabbit
	var rc: Color = Color(0.95, 0.85, 0.7)
	for dy in range(S - 4):
		for dx in range(S - 4):
			img.set_pixel(main.rabbit_x * S + 2 + dx, main.rabbit_y * S + 2 + dy, rc)
	img.save_png("/tmp/wtb_v18.png")
	print("SHOT v18 element=", main.surge_element_names[main.surge_element], " line=", line_y, " charms=", main.charms)
	get_tree().quit()
