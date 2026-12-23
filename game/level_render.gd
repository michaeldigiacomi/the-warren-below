extends Node
## Level-render harness: builds a "game level" showcase view of The Meadow
## Hill — a composed scene with sky, sun, hills, the warren entrance,
## tunnel cross-section, spring, crystal vein, and the rabbit — rendered
## through the real Godot pipeline (GUI mode, real viewport capture).
##
## This is a presentation render (like a store screenshot / level reveal),
## not the live game loop. It exists so the world can be seen as a level.

const CELL := 32
const VIEW_W := 40
const VIEW_H := 24

enum Terrain { AIR, SOIL, CLAY, ROCK, ROOTMAT, MUD, CRYSTAL, WATER, RUBBLE }

var root: Node2D
var tex := {}

func _ready() -> void:
	_load_textures()
	root = Node2D.new()
	add_child(root)
	_build_sky()
	_build_hills()
	_build_terrain()
	_build_water()
	_build_crystals()
	_build_plants()
	_build_entrance()
	_build_rabbit()
	_build_labels()
	await get_tree().create_timer(1.2).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		print("LEVEL RENDER FAILED: null image")
		get_tree().quit(1)
		return
	img.save_png("/tmp/wtb_level_render.png")
	print("LEVEL RENDER saved /tmp/wtb_level_render.png ", img.get_width(), "x", img.get_height())
	get_tree().quit()

func _load_textures() -> void:
	var names := {
		"soil": "res://art/tiles/ai_soil.png",
		"clay": "res://art/tiles/ai_clay.png",
		"rock": "res://art/tiles/ai_rock.png",
		"rootmat": "res://art/tiles/ai_rootmat.png",
		"mud": "res://art/tiles/ai_mud.png",
		"crystal": "res://art/tiles/ai_crystal.png",
		"water": "res://art/tiles/ai_water.png",
		"rubble": "res://art/tiles/ai_rubble.png",
		"rabbit": "res://art/chars/rabbit_idle.png",
		"light": "res://art/fx/ai_light.png",
		"lantern": "res://art/deployables/ai_lantern.png",
		"shoring": "res://art/deployables/ai_shoring.png",
		"ladder": "res://art/deployables/ai_ladder.png",
	}
	for k in names:
		if ResourceLoader.exists(names[k]):
			tex[k] = load(names[k])

func _build_sky() -> void:
	# Gradient sky: warm morning gradient via layered ColorRects
	var sky := Node2D.new()
	sky.z_index = -100
	root.add_child(sky)
	var bands := [
		Color(0.55, 0.75, 0.95),  # top: blue
		Color(0.70, 0.82, 0.95),
		Color(0.85, 0.88, 0.92),
		Color(0.98, 0.90, 0.75),  # horizon: warm
	]
	var band_h := int(VIEW_H * CELL * 0.55 / bands.size())
	for i in range(bands.size()):
		var r := ColorRect.new()
		r.color = bands[i]
		r.size = Vector2(VIEW_W * CELL, band_h)
		r.position = Vector2(0, i * band_h)
		sky.add_child(r)
	# Sun
	var sun := ColorRect.new()
	sun.color = Color(1.0, 0.95, 0.7)
	sun.size = Vector2(CELL * 2.2, CELL * 2.2)
	sun.position = Vector2(VIEW_W * CELL * 0.78, CELL * 1.2)
	sun.z_index = -99
	root.add_child(sun)
	var sun_light := PointLight2D.new()
	if tex.has("light"):
		sun_light.texture = tex["light"]
	sun_light.energy = 2.0
	sun_light.texture_scale = 8.0
	sun_light.color = Color(1.0, 0.95, 0.8)
	sun.add_child(sun_light)

func _build_hills() -> void:
	# Rolling green hills behind the terrain line
	var hills := Node2D.new()
	hills.z_index = -50
	root.add_child(hills)
	var hill_color := Color(0.45, 0.62, 0.35)
	var base_y := int(VIEW_H * CELL * 0.52)
	for i in range(VIEW_W):
		var h := int(2.2 * CELL + 1.6 * CELL * sin(i * 0.35) + 0.8 * CELL * sin(i * 0.9 + 1.3))
		var r := ColorRect.new()
		r.color = hill_color.darkened(0.05 * (i % 3))
		r.size = Vector2(CELL, h)
		r.position = Vector2(i * CELL, base_y - h + 3 * CELL)
		hills.add_child(r)

func _build_terrain() -> void:
	var ground := Node2D.new()
	ground.z_index = 0
	root.add_child(ground)
	var surface_row := int(VIEW_H * 0.55)
	for y in range(surface_row, VIEW_H):
		for x in range(VIEW_W):
			var depth := y - surface_row
			var t: int
			if depth < 2:
				t = Terrain.SOIL
			elif depth < 5:
				t = Terrain.SOIL if (x * 7 + y * 13) % 5 != 0 else Terrain.CLAY
			elif depth < 9:
				t = Terrain.CLAY if (x * 3 + y * 11) % 4 != 0 else Terrain.ROCK
			else:
				t = Terrain.ROCK if (x * 5 + y * 17) % 6 != 0 else Terrain.MUD
			var key := _terrain_key(t)
			if tex.has(key):
				var spr := Sprite2D.new()
				spr.texture = tex[key]
				spr.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
				spr.modulate = _terrain_tint(t)
				ground.add_child(spr)
			else:
				var r := ColorRect.new()
				r.color = Color(0.4, 0.3, 0.2)
				r.size = Vector2(CELL, CELL)
				r.position = Vector2(x * CELL, y * CELL)
				ground.add_child(r)

func _terrain_key(t: int) -> String:
	match t:
		Terrain.SOIL: return "soil"
		Terrain.CLAY: return "clay"
		Terrain.ROCK: return "rock"
		Terrain.MUD: return "mud"
		Terrain.CRYSTAL: return "crystal"
		Terrain.WATER: return "water"
		Terrain.ROOTMAT: return "rootmat"
		Terrain.RUBBLE: return "rubble"
		_: return "soil"

func _terrain_tint(t: int) -> Color:
	match t:
		Terrain.SOIL: return Color(1.0, 0.95, 0.85)
		Terrain.CLAY: return Color(1.05, 0.85, 0.70)
		Terrain.ROCK: return Color(0.85, 0.88, 1.0)
		Terrain.MUD: return Color(0.9, 0.8, 0.65)
		_: return Color(1, 1, 1)

func _build_water() -> void:
	# The spring: a pool in a dug chamber at depth
	var water_layer := Node2D.new()
	water_layer.z_index = 2
	root.add_child(water_layer)
	var surface_row := int(VIEW_H * 0.55)
	var pool_cx := VIEW_W / 2
	var pool_cy := surface_row + 7
	for y in range(pool_cy, pool_cy + 3):
		for x in range(pool_cx - 3, pool_cx + 4):
			# carve the chamber (air) around the pool
			_clear_cell(x, y)
			if tex.has("water"):
				var spr := Sprite2D.new()
				spr.texture = tex["water"]
				spr.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
				spr.modulate = Color(0.7, 0.9, 1.2)
				water_layer.add_child(spr)
			var wl := PointLight2D.new()
			if tex.has("light"):
				wl.texture = tex["light"]
			wl.energy = 0.8
			wl.texture_scale = 3.0
			wl.color = Color(0.6, 0.85, 1.0)
			wl.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
			water_layer.add_child(wl)

func _clear_cell(x: int, y: int) -> void:
	# remove any terrain sprite at this cell from the ground layer
	for c in root.get_children():
		if c.z_index == 0:
			for child in c.get_children():
				if child is Sprite2D and child.position == Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2):
					child.queue_free()

func _build_crystals() -> void:
	var crystal_layer := Node2D.new()
	crystal_layer.z_index = 3
	root.add_child(crystal_layer)
	var surface_row := int(VIEW_H * 0.55)
	var spots := [
		Vector2i(VIEW_W / 2 + 5, surface_row + 8),
		Vector2i(VIEW_W / 2 + 5, surface_row + 9),
		Vector2i(VIEW_W / 2 - 5, surface_row + 8),
		Vector2i(VIEW_W / 2 - 6, surface_row + 10),
	]
	for p in spots:
		if tex.has("crystal"):
			var spr := Sprite2D.new()
			spr.texture = tex["crystal"]
			spr.position = Vector2(p.x * CELL + CELL / 2, p.y * CELL + CELL / 2)
			spr.modulate = Color(0.85, 1.0, 1.2)
			crystal_layer.add_child(spr)
		var cl := PointLight2D.new()
		if tex.has("light"):
			cl.texture = tex["light"]
		cl.energy = 1.2
		cl.texture_scale = 2.5
		cl.color = Color(0.7, 0.9, 1.2)
		cl.position = Vector2(p.x * CELL + CELL / 2, p.y * CELL + CELL / 2)
		crystal_layer.add_child(cl)

func _build_plants() -> void:
	# Root-mat garden + grass tufts on the surface
	var plants := Node2D.new()
	plants.z_index = 4
	root.add_child(plants)
	var surface_row := int(VIEW_H * 0.55)
	# grass tufts along the surface
	for x in range(VIEW_W):
		if (x * 13) % 7 < 3:
			var g := ColorRect.new()
			g.color = Color(0.35, 0.55, 0.25)
			g.size = Vector2(CELL * 0.5, CELL * 0.6)
			g.position = Vector2(x * CELL + CELL * 0.25, surface_row * CELL - CELL * 0.5)
			plants.add_child(g)
	# root-mat patch
	var rm_cx := VIEW_W / 2 + 6
	for y in range(surface_row - 1, surface_row + 1):
		for x in range(rm_cx - 2, rm_cx + 3):
			if tex.has("rootmat"):
				var spr := Sprite2D.new()
				spr.texture = tex["rootmat"]
				spr.position = Vector2(x * CELL + CELL / 2, y * CELL + CELL / 2)
				spr.modulate = Color(0.75, 1.1, 0.7)
				plants.add_child(spr)

func _build_entrance() -> void:
	# The warren entrance: a shaft with shoring + ladder, and a tunnel
	var struct := Node2D.new()
	struct.z_index = 5
	root.add_child(struct)
	var surface_row := int(VIEW_H * 0.55)
	var shaft_x := VIEW_W / 2
	# shaft: carve air down from surface
	for y in range(surface_row, surface_row + 6):
		_clear_cell(shaft_x, y)
	# shoring at the shaft mouth
	if tex.has("shoring"):
		var sh := Sprite2D.new()
		sh.texture = tex["shoring"]
		sh.position = Vector2(shaft_x * CELL + CELL / 2, (surface_row + 1) * CELL + CELL / 2)
		struct.add_child(sh)
	# ladder down the shaft
	if tex.has("ladder"):
		for y in range(surface_row + 1, surface_row + 5):
			var ld := Sprite2D.new()
			ld.texture = tex["ladder"]
			ld.position = Vector2(shaft_x * CELL + CELL / 2, y * CELL + CELL / 2)
			struct.add_child(ld)
	# a lantern at the shaft base
	if tex.has("lantern"):
		var ln := Sprite2D.new()
		ln.texture = tex["lantern"]
		ln.position = Vector2((shaft_x + 1) * CELL + CELL / 2, (surface_row + 5) * CELL + CELL / 2)
		struct.add_child(ln)
		var ll := PointLight2D.new()
		if tex.has("light"):
			ll.texture = tex["light"]
		ll.energy = 1.5
		ll.texture_scale = 4.0
		ll.color = Color(1.0, 0.85, 0.6)
		ll.position = Vector2((shaft_x + 1) * CELL + CELL / 2, (surface_row + 5) * CELL + CELL / 2)
		struct.add_child(ll)

func _build_rabbit() -> void:
	var rb := Node2D.new()
	rb.z_index = 10
	root.add_child(rb)
	var surface_row := int(VIEW_H * 0.55)
	if tex.has("rabbit"):
		var spr := Sprite2D.new()
		spr.texture = tex["rabbit"]
		spr.position = Vector2((VIEW_W / 2 - 2) * CELL + CELL / 2, (surface_row - 1) * CELL + CELL / 2)
		spr.scale = Vector2(1.3, 1.3)
		rb.add_child(spr)
		var rl := PointLight2D.new()
		if tex.has("light"):
			rl.texture = tex["light"]
		rl.energy = 1.8
		rl.texture_scale = 5.0
		rl.color = Color(1.0, 0.92, 0.75)
		spr.add_child(rl)

func _build_labels() -> void:
	# Minimal in-world labels (like a level reveal)
	var label_layer := Node2D.new()
	label_layer.z_index = 20
	root.add_child(label_layer)
	var surface_row := int(VIEW_H * 0.55)
	_add_label(label_layer, "The Meadow Hill", Vector2(VIEW_W * CELL * 0.5, CELL * 1.0), 28)
	_add_label(label_layer, "the warren entrance", Vector2((VIEW_W / 2) * CELL, (surface_row + 6.5) * CELL), 14)
	_add_label(label_layer, "the spring", Vector2((VIEW_W / 2) * CELL, (surface_row + 10.5) * CELL), 14)
	_add_label(label_layer, "crystal vein", Vector2((VIEW_W / 2 + 5) * CELL, (surface_row + 11) * CELL), 14)

func _add_label(parent: Node2D, text: String, pos: Vector2, size: int) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos - Vector2(60, 0)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(120, 0)
	parent.add_child(l)