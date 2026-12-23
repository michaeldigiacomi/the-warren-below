extends Node2D
## The Warren Below — main scene. Prototype scope: digging, climbing,
## all four elemental surges, charms, deployables, shop, and return
## (spec §4, §5, §9). Greybox art until the art pass proves the feel.

# Global canvas lift: brighter scene so it reads on phone screens.
var canvas_modulate := Color(1.12, 1.10, 1.05)

const CELL := 24
const WIDTH := 60
const HEIGHT := 40

enum Terrain { AIR, SOIL, CLAY, ROCK, ROOTMAT, MUD, CRYSTAL, WATER, RUBBLE }
enum SurgeElement { WATER, EMBER, AIR, EARTH }

# Deployable kinds (spec §4.4)
enum Deployable { SHORING, FIREBREAK, SLUICE, LANTERN, LADDER }

var cells: Array = []          # 2D array of Terrain
var water: Array = []          # 2D float water level
var burning: Array = []        # 2D bool
var deployables: Array = []    # Array of {kind, x, y, damaged}
var rabbit_x := WIDTH / 2
var rabbit_y := 0
var rabbit_health := 100.0
var max_health := 100.0
var rabbit_breath := 100.0
var lantern_fuel := 100.0
var lantern_max := 100.0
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
var surge_element: int = SurgeElement.WATER
var elapsed := 0.0

# Charms (spec §4.1): kind -> charges
var charms := {}               # {SurgeElement: int}
var charm_order: Array = []    # insertion order for HUD
var sniff_used := false

# Shop upgrades (spec §4.1)
var shop_upgrades := {}

var grid: Node2D
var bg_layer: Node2D
var light_layer: Node2D
var rabbit_node: Sprite2D
var hud: Label
var camera: Camera2D
var dig_target := Vector2i(-1, -1)
var dig_progress := 0.0
var build_mode := false        # toggle: dig vs build/repair
var selected_deployable: int = Deployable.SHORING

# Loaded sprite textures (art pass)
var tile_textures := {}
var deployable_textures := {}
var light_texture: Texture2D
var bg_texture: Texture2D
var rabbit_texture: Texture2D
var charm_textures := {}

var terrain_colors := {
	Terrain.AIR: Color(0.05, 0.08, 0.06),
	Terrain.SOIL: Color(0.42, 0.31, 0.21),
	Terrain.CLAY: Color(0.55, 0.40, 0.28),
	Terrain.ROCK: Color(0.38, 0.38, 0.44),
	Terrain.ROOTMAT: Color(0.32, 0.48, 0.22),
	Terrain.MUD: Color(0.34, 0.26, 0.18),
	Terrain.CRYSTAL: Color(0.55, 0.75, 0.95),
	Terrain.WATER: Color(0.15, 0.45, 0.75, 0.8),
	Terrain.RUBBLE: Color(0.4, 0.38, 0.35),
}

# Flat fallback colors used when a texture is missing; brighter and more
# distinct than the old palette so terrain types read apart at a glance.
var terrain_flat := {
	Terrain.AIR: Color(0.07, 0.10, 0.08),
	Terrain.SOIL: Color(0.48, 0.34, 0.20),
	Terrain.CLAY: Color(0.62, 0.44, 0.28),
	Terrain.ROCK: Color(0.42, 0.42, 0.50),
	Terrain.ROOTMAT: Color(0.30, 0.52, 0.20),
	Terrain.MUD: Color(0.38, 0.28, 0.16),
	Terrain.CRYSTAL: Color(0.60, 0.82, 1.00),
	Terrain.WATER: Color(0.16, 0.50, 0.85),
	Terrain.RUBBLE: Color(0.46, 0.43, 0.40),
}

# Per-terrain tint applied on top of AI textures to boost contrast between
# types (the generated sheets are all similar warm brown; tints separate them).
var terrain_tint := {
	Terrain.AIR: Color(1, 1, 1, 1),
	Terrain.SOIL: Color(1.0, 0.95, 0.85),
	Terrain.CLAY: Color(1.05, 0.85, 0.70),
	Terrain.ROCK: Color(0.85, 0.88, 1.0),
	Terrain.ROOTMAT: Color(0.75, 1.1, 0.70),
	Terrain.MUD: Color(0.9, 0.8, 0.65),
	Terrain.CRYSTAL: Color(0.85, 1.0, 1.2),
	Terrain.WATER: Color(0.7, 0.9, 1.2),
	Terrain.RUBBLE: Color(0.95, 0.92, 0.88),
}

var deployable_colors := {
	Deployable.SHORING: Color(0.6, 0.45, 0.25),
	Deployable.FIREBREAK: Color(0.5, 0.3, 0.2),
	Deployable.SLUICE: Color(0.3, 0.5, 0.6),
	Deployable.LANTERN: Color(0.9, 0.8, 0.4),
	Deployable.LADDER: Color(0.55, 0.4, 0.3),
}

var deployable_costs := {
	Deployable.SHORING: 2,
	Deployable.FIREBREAK: 2,
	Deployable.SLUICE: 3,
	Deployable.LANTERN: 1,
	Deployable.LADDER: 2,
}

var surge_element_names := {
	SurgeElement.WATER: "Flood",
	SurgeElement.EMBER: "Ember Storm",
	SurgeElement.AIR: "Gale",
	SurgeElement.EARTH: "Quake",
}

func _ready() -> void:
	_load_textures()
	# Apply the global canvas lift (see var above).
	self_modulate = canvas_modulate
	# layers must exist before generate(): generate() -> sample world can
	# append deployables, and _draw_grid() writes into grid/light_layer.
	# (Ordering bug fixed 2026-12-23: headless harness crashed at _draw_grid
	# with "Cannot call method 'add_child' on a null value".)
	# background parallax layer (behind everything)
	bg_layer = Node2D.new()
	bg_layer.z_index = -10
	add_child(bg_layer)
	if bg_texture:
		var bg := Sprite2D.new()
		bg.texture = bg_texture
		bg.centered = false
		bg.position = Vector2(-200, -200)
		bg.scale = Vector2(4, 4)
		# Darken the parallax bg so foreground tiles read as the focus.
		bg.modulate = Color(0.55, 0.55, 0.6)
		bg_layer.add_child(bg)
	grid = Node2D.new()
	add_child(grid)
	# light layer (PointLight2D sources, above grid)
	light_layer = Node2D.new()
	light_layer.z_index = 5
	add_child(light_layer)
	# particle layer (dirt bursts, above grid)
	particle_layer = Node2D.new()
	particle_layer.z_index = 6
	add_child(particle_layer)
	generate()
	_draw_grid()
	var dust_path := "res://art/fx/ai_dust.png"
	if not ResourceLoader.exists(dust_path):
		dust_path = "res://art/fx/dust.png"
	if ResourceLoader.exists(dust_path):
		dust_texture = load(dust_path)
	rabbit_node = Sprite2D.new()
	rabbit_node.texture = rabbit_texture
	rabbit_node.position = Vector2(rabbit_x * CELL + CELL / 2, rabbit_y * CELL + CELL / 2)
	# Slight upscale + warm tint so the rabbit pops against brown tiles.
	rabbit_node.scale = Vector2(1.15, 1.15)
	rabbit_node.modulate = Color(1.08, 1.02, 0.95)
	add_child(rabbit_node)
	# rabbit carries a lantern light
	var rabbit_light := PointLight2D.new()
	if light_texture:
		rabbit_light.texture = light_texture
	rabbit_light.energy = 1.6
	rabbit_light.texture_scale = 4.0
	rabbit_light.color = Color(1.0, 0.92, 0.75)
	rabbit_node.add_child(rabbit_light)
	camera = Camera2D.new()
	camera.position = Vector2(rabbit_x * CELL, rabbit_y * CELL)
	camera.zoom = Vector2(1.5, 1.5)
	add_child(camera)
	camera.make_current()
	hud = Label.new()
	hud.position = Vector2(10, 10)
	hud.add_theme_color_override("font_color", Color.WHITE)
	# Soft shadow so HUD text stays readable over bright tiles.
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hud.add_theme_constant_override("outline_size", 4)
	add_child(hud)
	# start with a water charm so the prototype is playable
	add_charm(SurgeElement.WATER)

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
	# --- Sample world: The Meadow Hill ---
	# A hand-authored starting settlement so the game opens on a real place.
	_generate_sample_world(rng)

func _generate_sample_world(rng: RandomNumberGenerator) -> void:
	var cx := WIDTH / 2
	# 1. The warren entrance: a shaft from the surface down to y=12
	for y in range(1, 13):
		cells[y][cx] = Terrain.AIR
	# 2. A branching tunnel network at depth (the starter warren)
	for x in range(cx - 8, cx + 9):
		if x >= 0 and x < WIDTH:
			cells[8][x] = Terrain.AIR
			cells[11][x] = Terrain.AIR
	for y in range(8, 12):
		cells[y][cx - 8] = Terrain.AIR
		cells[y][cx + 8] = Terrain.AIR
	# 3. Living chambers (wider rooms) along the tunnels
	for y in range(7, 10):
		for x in range(cx - 4, cx - 1):
			cells[y][x] = Terrain.AIR
	for y in range(9, 12):
		for x in range(cx + 2, cx + 6):
			cells[y][x] = Terrain.AIR
	# 4. The spring: a teal water pool in the deepest chamber
	for y in range(12, 15):
		for x in range(cx - 2, cx + 3):
			cells[y][x] = Terrain.WATER
			water[y][x] = 1.0
	# 5. Crystal vein near the spring (the valley's treasure)
	cells[13][cx + 4] = Terrain.CRYSTAL
	cells[14][cx + 4] = Terrain.CRYSTAL
	cells[13][cx - 4] = Terrain.CRYSTAL
	# 6. Root-mat garden patch (forage) near the entrance
	for y in range(3, 6):
		for x in range(cx + 3, cx + 7):
			cells[y][x] = Terrain.ROOTMAT
	# 7. Starter deployables: shoring in the shaft, a lantern at the warren
	#    heart, and a ladder by the spring (placed via the game API later;
	#    here we just pre-mark the cells as dug and leave placement to run
	#    start). Pre-place by appending to the deployables array.
	deployables.append({"kind": Deployable.SHORING, "x": cx, "y": 5, "damaged": false})
	deployables.append({"kind": Deployable.LANTERN, "x": cx - 3, "y": 8, "damaged": false})
	deployables.append({"kind": Deployable.LADDER, "x": cx + 3, "y": 12, "damaged": false})
	# 8. Rabbit starts at the warren entrance on the surface
	rabbit_x = cx
	rabbit_y = 0

func _load_textures() -> void:
	# Terrain tiles
	var tile_names := {
		Terrain.AIR: "air", Terrain.SOIL: "soil", Terrain.CLAY: "clay",
		Terrain.ROCK: "rock", Terrain.ROOTMAT: "rootmat", Terrain.MUD: "mud",
		Terrain.CRYSTAL: "crystal", Terrain.WATER: "water", Terrain.RUBBLE: "rubble",
	}
	for t in tile_names:
		# Prefer FLAT readable tiles; fall back to AI, then procedural.
		var flat_path := "res://art/tiles/flat/%s.png" % tile_names[t]
		var ai_path := "res://art/tiles/ai_%s.png" % tile_names[t]
		var proc_path := "res://art/tiles/%s.png" % tile_names[t]
		if ResourceLoader.exists(flat_path):
			tile_textures[t] = load(flat_path)
		elif ResourceLoader.exists(ai_path):
			tile_textures[t] = load(ai_path)
		elif ResourceLoader.exists(proc_path):
			tile_textures[t] = load(proc_path)
	# Deployables
	var dep_names := {
		Deployable.SHORING: "shoring", Deployable.FIREBREAK: "firebreak",
		Deployable.SLUICE: "sluice", Deployable.LANTERN: "lantern",
		Deployable.LADDER: "ladder",
	}
	for d in dep_names:
		# Prefer AI-generated deployables; fall back to procedural
		var ai_path := "res://art/deployables/ai_%s.png" % dep_names[d]
		var proc_path := "res://art/deployables/%s.png" % dep_names[d]
		if ResourceLoader.exists(ai_path):
			deployable_textures[d] = load(ai_path)
		elif ResourceLoader.exists(proc_path):
			deployable_textures[d] = load(proc_path)
	# Rabbit (AI-generated pose set preferred; fall back to procedural)
	var rabbit_path := "res://art/chars/rabbit_idle.png"
	if not ResourceLoader.exists(rabbit_path):
		rabbit_path = "res://art/chars/rabbit.png"
	if ResourceLoader.exists(rabbit_path):
		rabbit_texture = load(rabbit_path)
	# Charms
	var charm_names := {
		SurgeElement.WATER: "water", SurgeElement.EMBER: "ember",
		SurgeElement.AIR: "air", SurgeElement.EARTH: "earth",
	}
	for c in charm_names:
		# Prefer AI-generated charms; fall back to procedural
		var ai_path := "res://art/charms/ai_%s.png" % charm_names[c]
		var proc_path := "res://art/charms/%s.png" % charm_names[c]
		if ResourceLoader.exists(ai_path):
			charm_textures[c] = load(ai_path)
		elif ResourceLoader.exists(proc_path):
			charm_textures[c] = load(proc_path)
	# Light + background + grass (fx)
	var light_path := "res://art/fx/ai_light.png"
	if not ResourceLoader.exists(light_path):
		light_path = "res://art/fx/light.png"
	if ResourceLoader.exists(light_path):
		light_texture = load(light_path)
	var bg_path := "res://art/fx/background.png"
	if ResourceLoader.exists(bg_path):
		bg_texture = load(bg_path)
	var grass_path := "res://art/tiles/soil_grass.png"
	if ResourceLoader.exists(grass_path):
		tile_textures["soil_grass"] = load(grass_path)
	# Flat grass-topped soil for the surface row (flat pass has its own edge,
	# but keep a dedicated grass tile when present)
	var flat_grass := "res://art/tiles/flat/soil.png"
	if ResourceLoader.exists(flat_grass) and not tile_textures.has("soil_grass"):
		tile_textures["soil_grass"] = load(flat_grass)
	# Tile variations (break up repetition): soil_v0..2, clay_v0..2, rock_v0..2
	for base in ["soil", "clay", "rock"]:
		for v in range(3):
			var path := "res://art/tiles/%s_v%d.png" % [base, v]
			if ResourceLoader.exists(path):
				tile_textures["%s_v%d" % [base, v]] = load(path)
	# Water animation frames
	for f in range(4):
		var path := "res://art/tiles/water_f%d.png" % f
		if ResourceLoader.exists(path):
			tile_textures["water_f%d" % f] = load(path)

func _draw_grid() -> void:
	for child in grid.get_children():
		child.queue_free()
	# clear old deployable lights
	if light_layer:
		for child in light_layer.get_children():
			child.queue_free()
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var t: int = cells[y][x]
			# surface row uses grass-topped soil
			var tex_key: String = ""
			if y == 1 and t == Terrain.SOIL and tile_textures.has("soil_grass"):
				var spr := Sprite2D.new()
				spr.texture = tile_textures["soil_grass"]
				spr.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
				grid.add_child(spr)
				continue
			# tile variations: only when flat variants are absent (flat tiles
			# are already distinct; the old _v0..2 variants were AI-texture only)
			var variant_key: String = ""
			if not tile_textures.has(t) and (t == Terrain.SOIL or t == Terrain.CLAY or t == Terrain.ROCK):
				var base_name := "soil" if t == Terrain.SOIL else ("clay" if t == Terrain.CLAY else "rock")
				var v := (x * 73 + y * 151) % 3
				variant_key = "%s_v%d" % [base_name, v]
			# water animation frame (cycles over time)
			if t == Terrain.WATER and not tile_textures.has(t):
				var frame := int(elapsed * 6.0 + x * 0.5 + y * 0.3) % 4
				var wk := "water_f%d" % frame
				if tile_textures.has(wk):
					variant_key = wk
			# resolve the texture key: variant if present, else base terrain
			var resolved: String = ""
			if variant_key != "" and tile_textures.has(variant_key):
				resolved = variant_key
			elif tile_textures.has(t):
				# tile_textures keyed by int for base terrain; check via names
				resolved = ""
			if resolved != "":
				var spr := Sprite2D.new()
				spr.texture = tile_textures[resolved]
				spr.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
				# tint AI textures per terrain type so types read apart
				if terrain_tint.has(t):
					spr.modulate = terrain_tint[t]
				grid.add_child(spr)
			elif tile_textures.has(t):
				var spr := Sprite2D.new()
				spr.texture = tile_textures[t]
				spr.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
				if terrain_tint.has(t):
					spr.modulate = terrain_tint[t]
				grid.add_child(spr)
			else:
				var rect := ColorRect.new()
				rect.color = terrain_flat.get(t, terrain_colors[t])
				rect.size = Vector2(CELL, CELL)
				rect.position = Vector2(x * CELL, y * CELL)
				grid.add_child(rect)
	# draw deployables on top
	for d in deployables:
		if deployable_textures.has(d.kind):
			var spr := Sprite2D.new()
			spr.texture = deployable_textures[d.kind]
			spr.position = Vector2(d.x * CELL + CELL / 2, d.y * CELL + CELL / 2)
			if d.damaged:
				spr.modulate = Color(1, 1, 1, 0.5)
			grid.add_child(spr)
			# lantern deployables cast light
			if d.kind == Deployable.LANTERN and not d.damaged and light_texture:
				var pl := PointLight2D.new()
				pl.texture = light_texture
				pl.energy = 1.0
				pl.texture_scale = 2.5
				pl.color = Color(1.0, 0.85, 0.6)
				pl.position = Vector2(d.x * CELL + CELL / 2, d.y * CELL + CELL / 2)
				light_layer.add_child(pl)
		else:
			var rect := ColorRect.new()
			rect.color = deployable_colors[d.kind]
			if d.damaged:
				rect.color = rect.color.darkened(0.5)
			rect.size = Vector2(CELL, CELL)
			rect.position = Vector2(d.x * CELL, d.y * CELL)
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

# ------------------------------------------------------------------
# Charms (spec §4.1)
# ------------------------------------------------------------------
func add_charm(element: int) -> void:
	if not charms.has(element):
		charms[element] = 3
		charm_order.append(element)

func use_charm(element: int) -> bool:
	if not charms.has(element) or charms[element] <= 0:
		return false
	charms[element] -= 1
	_apply_charm_effect(element)
	return true

func _apply_charm_effect(element: int) -> void:
	match element:
		SurgeElement.WATER:
			_douse_fire(rabbit_x, rabbit_y, 2)
		SurgeElement.EMBER:
			_ignite_around(rabbit_x, rabbit_y, 1)
		SurgeElement.AIR:
			var target_y: int = max(0, rabbit_y - 3)
			if _is_open(rabbit_x, target_y):
				rabbit_y = target_y
				climbing = true
		SurgeElement.EARTH:
			place_deployable(Deployable.SHORING, rabbit_x, rabbit_y, true)

func _douse_fire(cx: int, cy: int, radius: int) -> void:
	for y in range(max(0, cy - radius), min(HEIGHT, cy + radius + 1)):
		for x in range(max(0, cx - radius), min(WIDTH, cx + radius + 1)):
			if burning[y][x]:
				burning[y][x] = false
			if cells[y][x] == Terrain.WATER:
				cells[y][x] = Terrain.AIR
				water[y][x] = 0.0
	_draw_grid()

func _ignite_around(cx: int, cy: int, radius: int) -> void:
	for y in range(max(0, cy - radius), min(HEIGHT, cy + radius + 1)):
		for x in range(max(0, cx - radius), min(WIDTH, cx + radius + 1)):
			if cells[y][x] == Terrain.ROOTMAT or cells[y][x] == Terrain.SOIL:
				burning[y][x] = true
	_draw_grid()

# ------------------------------------------------------------------
# Deployables (spec §4.4) and repairability
# ------------------------------------------------------------------
func place_deployable(kind: int, x: int, y: int, free: bool = false) -> bool:
	if not _is_open(x, y):
		return false
	if not free:
		var cost: int = deployable_costs[kind]
		if scrap < cost:
			return false
		scrap -= cost
	deployables.append({"kind": kind, "x": x, "y": y, "damaged": false})
	_draw_grid()
	return true

func repair_deployable(x: int, y: int) -> bool:
	for d in deployables:
		if d.x == x and d.y == y and d.damaged:
			if scrap < 1:
				return false
			scrap -= 1
			d.damaged = false
			_draw_grid()
			return true
	return false

func _damage_deployables_in(x: int, y: int) -> void:
	for d in deployables:
		if d.x == x and d.y == y:
			d.damaged = true

func _is_shored(x: int, y: int) -> bool:
	for d in deployables:
		if d.kind == Deployable.SHORING and not d.damaged:
			if abs(d.x - x) <= 1 and abs(d.y - y) <= 1:
				return true
	return false

# ------------------------------------------------------------------
# The sniff comeback relic (spec §4.1)
# ------------------------------------------------------------------
func use_sniff() -> Array:
	if sniff_used:
		return []
	sniff_used = true
	var safe := []
	for y in range(0, surge_line_y):
		for x in range(WIDTH):
			if _is_open(x, y):
				safe.append(Vector2i(x, y))
	return safe

# ------------------------------------------------------------------
# Shop (spec §4.1)
# ------------------------------------------------------------------
func buy(item: String) -> bool:
	var costs := {
		"lantern_upgrade": 5, "carry_upgrade": 8, "health_upgrade": 6,
		"charm_water": 10, "charm_ember": 10, "charm_air": 10, "charm_earth": 10,
	}
	if not costs.has(item) or scrap < costs[item]:
		return false
	scrap -= costs[item]
	shop_upgrades[item] = shop_upgrades.get(item, 0) + 1
	match item:
		"lantern_upgrade":
			lantern_max += 50
			lantern_fuel = lantern_max
		"carry_upgrade":
			carry_capacity += 10
		"health_upgrade":
			max_health += 25
			rabbit_health = max_health
		"charm_water":
			add_charm(SurgeElement.WATER)
		"charm_ember":
			add_charm(SurgeElement.EMBER)
		"charm_air":
			add_charm(SurgeElement.AIR)
		"charm_earth":
			add_charm(SurgeElement.EARTH)
	return true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var world_pos := get_global_mouse_position()
		var gx := int(world_pos.x / CELL)
		var gy := int(world_pos.y / CELL)
		if abs(gx - rabbit_x) <= 1 and abs(gy - rabbit_y) <= 1:
			if build_mode:
				# build/repair mode
				if _is_open(gx, gy):
					place_deployable(selected_deployable, gx, gy)
				else:
					repair_deployable(gx, gy)
			elif _is_solid(gx, gy):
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
	# toggle build mode with B
	if event is InputEventKey and event.pressed and event.keycode == KEY_B:
		build_mode = not build_mode
	# cycle deployable with N
	if event is InputEventKey and event.pressed and event.keycode == KEY_N:
		selected_deployable = (selected_deployable + 1) % deployable_costs.size()
	# use charms with 1-4
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1: use_charm(SurgeElement.WATER)
			KEY_2: use_charm(SurgeElement.EMBER)
			KEY_3: use_charm(SurgeElement.AIR)
			KEY_4: use_charm(SurgeElement.EARTH)
			KEY_R: use_sniff()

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
			_spawn_dirt_burst(dig_target.x, dig_target.y)
			_shake(2.0)
			cells[dig_target.y][dig_target.x] = Terrain.AIR
			dig_target = Vector2i(-1, -1)
			dig_progress = 0.0
			_draw_grid()
	# surge
	_step_surge(delta)
	# fire spread during ember surge
	if surge_element == SurgeElement.EMBER and surge_active:
		_spread_fire(delta)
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
	# camera shake decay
	if shake_amount > 0.1:
		camera.offset = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))
		shake_amount *= 0.85
	else:
		camera.offset = Vector2.ZERO

func _spread_fire(delta: float) -> void:
	for y in range(HEIGHT):
		for x in range(WIDTH):
			if burning[y][x]:
				# ignite flammable neighbours
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and nx < WIDTH and ny >= 0 and ny < HEIGHT:
						if (cells[ny][nx] == Terrain.ROOTMAT or cells[ny][nx] == Terrain.SOIL) and not burning[ny][nx]:
							burning[ny][nx] = true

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
		surge_line_y = max(0, surge_line_y - int(delta * 4.0))
		_apply_surge_element()
		if surge_line_y <= 0:
			surge_phase = "fury"
		_draw_grid()

func _apply_surge_element() -> void:
	"""Apply the active surge element's effect (spec §4.7, §5)."""
	match surge_element:
		SurgeElement.WATER:
			for x in range(WIDTH):
				for y in range(surge_line_y, HEIGHT):
					if cells[y][x] != Terrain.AIR:
						cells[y][x] = Terrain.WATER
						water[y][x] = 1.0
						_damage_deployables_in(x, y)
		SurgeElement.EMBER:
			for x in range(WIDTH):
				for y in range(surge_line_y, HEIGHT):
					if (cells[y][x] == Terrain.ROOTMAT or cells[y][x] == Terrain.SOIL) and not burning[y][x]:
						burning[y][x] = true
		SurgeElement.AIR:
			# gale: push the rabbit and blow out lanterns below the line
			if rabbit_y >= surge_line_y:
				rabbit_x = min(WIDTH - 1, rabbit_x + 1)
				lantern_fuel = max(0.0, lantern_fuel - 5.0)
		SurgeElement.EARTH:
			# quake: unshored solid cells collapse into rubble
			for x in range(WIDTH):
				for y in range(surge_line_y, HEIGHT):
					if _is_solid(x, y) and not _is_shored(x, y):
						cells[y][x] = Terrain.RUBBLE
						_damage_deployables_in(x, y)

func _update_rabbit() -> void:
	rabbit_node.position = Vector2(rabbit_x * CELL + CELL / 2, rabbit_y * CELL + CELL / 2)
	camera.position = Vector2(rabbit_x * CELL, rabbit_y * CELL)
	# camera follows smoothly with a slight look-ahead in the dig direction
	var target := Vector2(rabbit_x * CELL, rabbit_y * CELL)
	camera.position = camera.position.lerp(target, 0.2)

# ------------------------------------------------------------------
# Digging juice (spec §4 feel): dirt-burst particles + screen shake
# ------------------------------------------------------------------
var particle_layer: Node2D
var dust_texture: Texture2D
var shake_amount := 0.0

func _spawn_dirt_burst(cx: int, cy: int) -> void:
	if not particle_layer or not dust_texture:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _i in range(8):
		var p := GPUParticles2D.new()
		p.amount = 1
		p.lifetime = 0.5
		p.one_shot = true
		p.explosiveness = 1.0
		p.texture = dust_texture
		p.position = Vector2(cx * CELL + CELL / 2, cy * CELL + CELL / 2)
		p.direction = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1.5, -0.3)).normalized()
		p.spread = 60.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 90.0
		p.gravity = Vector2(0, 300)
		p.amount_ratio = 1.0
		p.emitting = true
		particle_layer.add_child(p)
		# auto-free after lifetime
		get_tree().create_timer(0.6).timeout.connect(p.queue_free)

func _shake(amount: float) -> void:
	shake_amount = max(shake_amount, amount)

func _update_hud() -> void:
	var charm_text := ""
	for element in charm_order:
		charm_text += "%s:%d " % [surge_element_names[element], charms[element]]
	var mode_text := "BUILD" if build_mode else "DIG"
	hud.text = "HP %d/%d  Breath %d  Lantern %d/%d\nLoot %d  Scrap %d  Mode %s\nSurge: %s  Line y=%d\nCharms: %s\n%s" % [
		int(rabbit_health), int(max_health), int(rabbit_breath),
		int(lantern_fuel), int(lantern_max),
		loot, scrap, mode_text,
		surge_element_names[surge_element], surge_line_y,
		charm_text,
		result if over else "Dig: click. B=build mode. N=cycle. 1-4=charms. R=sniff."
	]
