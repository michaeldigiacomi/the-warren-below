extends Node2D
## The Warren Below — main scene. Prototype scope: digging, climbing,
## one flood surge, loot, and return (spec §9). Greybox art until week 1
## proves the escape race is fun.

const CELL := 24
const WIDTH := 60
const HEIGHT := 40

enum Terrain { AIR, SOIL, CLAY, ROCK, ROOTMAT, MUD, CRYSTAL, WATER, RUBBLE }

var cells: Array = []          # 2D array of Terrain
var water: Array = []          # 2D float water level
var burning: Array = []        # 2D bool
var rabbit_x := WIDTH / 2
var rabbit_y := 0
var rabbit_health := 100.0
var rabbit_breath := 100.0
var lantern_fuel := 100.0
var carry := 0.0
var carry_capacity := 20.0
var climbing := false
var loot := 0
var scrap := 0
var over := false
var result := ""
var surge_phase := "calm"      # calm | stirring | surge | fury
var surge_timer := 0.0
var surge_line_y := HEIGHT     # rising line
var surge_active := false
var elapsed := 0.0

var grid: Node2D
var rabbit_node: ColorRect
var hud: Label
var camera: Camera2D
var dig_target := Vector2i(-1, -1)
var dig_progress := 0.0

var terrain_colors := {
	Terrain.AIR: Color(0.05, 0.08, 0.06),
	Terrain.SOIL: Color(0.35, 0.26, 0.18),
	Terrain.CLAY: Color(0.45, 0.33, 0.24),
	Terrain.ROCK: Color(0.32, 0.32, 0.36),
	Terrain.ROOTMAT: Color(0.30, 0.40, 0.20),
	Terrain.MUD: Color(0.28, 0.22, 0.16),
	Terrain.CRYSTAL: Color(0.55, 0.75, 0.95),
	Terrain.WATER: Color(0.15, 0.45, 0.75, 0.8),
	Terrain.RUBBLE: Color(0.4, 0.38, 0.35),
}

func _ready() -> void:
	generate()
	grid = Node2D.new()
	add_child(grid)
	_draw_grid()
	rabbit_node = ColorRect.new()
	rabbit_node.color = Color(0.95, 0.85, 0.7)
	rabbit_node.size = Vector2(CELL - 4, CELL - 4)
	rabbit_node.position = Vector2(rabbit_x * CELL + 2, rabbit_y * CELL + 2)
	add_child(rabbit_node)
	camera = Camera2D.new()
	camera.position = Vector2(rabbit_x * CELL, rabbit_y * CELL)
	camera.zoom = Vector2(1.5, 1.5)
	add_child(camera)
	camera.make_current()
	hud = Label.new()
	hud.position = Vector2(10, 10)
	hud.add_theme_color_override("font_color", Color.WHITE)
	add_child(hud)
	# tap input handled via _unhandled_input

func generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	cells = []
	water = []
	burning = []
	for y in range(HEIGHT):
		var row := []
		var wrow := []
		var brow := []
		for x in range(WIDTH):
			if y == 0:
				row.append(Terrain.AIR)
			else:
				var depth := float(y) / float(HEIGHT)
				var r := rng.randf()
				var t: int
				if depth < 0.25:
					t = Terrain.SOIL if r < 0.85 else Terrain.CLAY
				elif depth < 0.5:
					t = Terrain.SOIL if r < 0.5 else (Terrain.CLAY if r < 0.8 else Terrain.ROOTMAT)
				elif depth < 0.75:
					t = Terrain.CLAY if r < 0.5 else (Terrain.ROCK if r < 0.85 else Terrain.MUD)
				else:
					t = Terrain.ROCK if r < 0.7 else (Terrain.CRYSTAL if r < 0.78 else Terrain.MUD)
				row.append(t)
			wrow.append(0.0)
			brow.append(false)
		cells.append(row)
		water.append(wrow)
		burning.append(brow)
	# air pockets
	for _i in range(WIDTH * HEIGHT / 40):
		var cx := rng.randi_range(0, WIDTH - 1)
		var cy := rng.randi_range(2, HEIGHT - 1)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var ny := cy + dy
				var nx := cx + dx
				if ny >= 0 and ny < HEIGHT and nx >= 0 and nx < WIDTH:
					cells[ny][nx] = Terrain.AIR

func _draw_grid() -> void:
	for child in grid.get_children():
		child.queue_free()
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var t: int = cells[y][x]
			var rect := ColorRect.new()
			rect.color = terrain_colors[t]
			rect.size = Vector2(CELL, CELL)
			rect.position = Vector2(x * CELL, y * CELL)
			grid.add_child(rect)

func _is_solid(x: int, y: int) -> bool:
	if x < 0 or x >= WIDTH or y < 0 or y >= HEIGHT:
		return false
	return cells[y][x] != Terrain.AIR and cells[y][x] != Terrain.WATER

func _is_open(x: int, y: int) -> bool:
	if x < 0 or x >= WIDTH or y < 0 or y >= HEIGHT:
		return false
	return cells[y][x] == Terrain.AIR

func _wide_space(x: int, y: int) -> bool:
	return _is_open(x - 1, y) and _is_open(x + 1, y)

func _apply_gravity() -> void:
	# A rabbit clinging in a 1-wide shaft stays put — climbing up should
	# not re-fall (spec §4.6).
	if climbing:
		return
	var fell := 0
	while _is_open(rabbit_x, rabbit_y + 1):
		if not _wide_space(rabbit_x, rabbit_y + 1):
			rabbit_y += 1
			climbing = true
			continue
		rabbit_y += 1
		climbing = false
		fell += 1
	if fell > 2:
		rabbit_health = max(0.0, rabbit_health - (fell - 2) * 5.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos := get_global_mouse_position()
		var gx := int(world_pos.x / CELL)
		var gy := int(world_pos.y / CELL)
		# adjacent only
		if abs(gx - rabbit_x) <= 1 and abs(gy - rabbit_y) <= 1:
			if _is_solid(gx, gy):
				dig_target = Vector2i(gx, gy)
				dig_progress = 0.0
			elif _is_open(gx, gy):
				var moving_up := gy < rabbit_y
				rabbit_x = gx
				rabbit_y = gy
				# Climbing up a narrow shaft sticks (spec §4.6).
				if moving_up and not _wide_space(gx, gy):
					climbing = true
				_apply_gravity()
				_update_rabbit()

func _dig_time(t: int) -> float:
	match t:
		Terrain.SOIL: return 0.3
		Terrain.CLAY: return 0.6
		Terrain.ROCK: return 1.2
		Terrain.ROOTMAT: return 0.3
		Terrain.MUD: return 0.8
		Terrain.CRYSTAL: return 1.5
		_: return 0.5

func _process(delta: float) -> void:
	if over:
		return
	elapsed += delta
	# digging
	if dig_target.x >= 0:
		var t: int = cells[dig_target.y][dig_target.x]
		dig_progress += delta
		var need := _dig_time(t)
		# carry penalty caps at 20% (spec §4)
		need *= 1.0 + min(0.20, 0.20 * (carry / carry_capacity))
		if dig_progress >= need:
			if t == Terrain.CRYSTAL:
				loot += 3
			elif t == Terrain.ROCK or t == Terrain.SOIL or t == Terrain.CLAY:
				scrap += 1
			cells[dig_target.y][dig_target.x] = Terrain.AIR
			dig_target = Vector2i(-1, -1)
			dig_progress = 0.0
			_draw_grid()
	# surge
	_step_surge(delta)
	# drowning / burning
	if cells[rabbit_y][rabbit_x] == Terrain.WATER:
		rabbit_breath = max(0.0, rabbit_breath - delta * 10.0)
		if rabbit_breath <= 0:
			rabbit_health = 0.0
	if burning[rabbit_y][rabbit_x]:
		rabbit_health = max(0.0, rabbit_health - delta * 15.0)
	if rabbit_health <= 0:
		over = true
		result = "died"
	elif rabbit_y <= 0:
		over = true
		result = "surfaced"
	_update_rabbit()
	_update_hud()

func _step_surge(delta: float) -> void:
	surge_timer += delta
	if surge_phase == "calm" and surge_timer > 20.0:
		surge_phase = "stirring"
		surge_timer = 0.0
	elif surge_phase == "stirring" and surge_timer > 10.0:
		surge_phase = "surge"
		surge_active = true
		surge_timer = 0.0
	elif surge_phase == "surge":
		surge_line_y = max(0, surge_line_y - int(delta * 40.0))
		for x in range(WIDTH):
			for y in range(surge_line_y, HEIGHT):
				if cells[y][x] != Terrain.AIR:
					cells[y][x] = Terrain.WATER
					water[y][x] = 1.0
		if surge_line_y <= 0:
			surge_phase = "fury"
		_draw_grid()

func _update_rabbit() -> void:
	rabbit_node.position = Vector2(rabbit_x * CELL + 2, rabbit_y * CELL + 2)
	camera.position = Vector2(rabbit_x * CELL, rabbit_y * CELL)

func _update_hud() -> void:
	hud.text = "HP %d  Breath %d  Lantern %d\nLoot %d  Scrap %d\nSurge: %s  Line y=%d\n%s" % [
		int(rabbit_health), int(rabbit_breath), int(lantern_fuel),
		loot, scrap, surge_phase, surge_line_y,
		result if over else "Dig: click adjacent cell. Move: click open cell."
	]
