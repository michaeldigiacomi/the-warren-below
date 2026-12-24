extends Node2D
## Playable Meadow Hill. The storybook plate is the level.
## Floors are points on that picture; a click walks Pip between them.

const IMG := 1024.0
const PLATE := 680.0

var origin: Vector2
var plate_scale: float
var rabbit: Sprite2D
var spots: Dictionary = {}
var target: Vector2 = Vector2.ZERO
var feet_offset: float = 62.0
var holes: Node2D

func _ready() -> void:
	plate_scale = PLATE / IMG
	origin = Vector2(640, 360) - Vector2(PLATE, PLATE) * 0.5
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.90, 0.84)
	bg.size = Vector2(1280, 720)
	bg.z_index = -10
	add_child(bg)
	var plate := Sprite2D.new()
	plate.texture = load("res://art/levels/meadow_hill_play.png")
	plate.centered = false
	plate.position = origin
	plate.scale = Vector2(plate_scale, plate_scale)
	add_child(plate)
	holes = Node2D.new()
	holes.z_index = 3
	add_child(holes)
	# Feet positions in the painting (pixels).
	spots = {
		"hatch": Vector2(490, 340),
		"platform": Vector2(348, 528),
		"stairs": Vector2(250, 760),
		"barrels": Vector2(455, 825),
		"falls": Vector2(700, 655),
	}
	rabbit = Sprite2D.new()
	rabbit.texture = load("res://art/chars/rabbit_idle.png")
	rabbit.scale = Vector2(0.34, 0.34)
	rabbit.z_index = 5
	add_child(rabbit)
	stand_at("platform")
	for name in spots:
		var mark := ColorRect.new()
		mark.color = Color(1, 0.92, 0.7, 0.0)
		mark.size = Vector2(8, 8)
		mark.position = _world(spots[name]) - Vector2(4, 4)
		mark.z_index = 4
		add_child(mark)

func stand_at(place: String) -> void:
	if not spots.has(place):
		return
	target = _body(_world(spots[place]))
	rabbit.position = target

func walk_to(place: String) -> void:
	if spots.has(place):
		target = _body(_world(spots[place]))

func dig_at_image(feet: Vector2) -> void:
	var center := _world(feet)
	# Light dug rim so the hole reads on both soil and dark walls.
	_add_hole(center, 48.0, Color(0.55, 0.38, 0.24))
	_add_hole(center, 34.0, Color(0.10, 0.06, 0.04))
	target = _body(center)
	rabbit.position = target

func _add_hole(center: Vector2, radius_px: float, color: Color) -> void:
	var hole := Polygon2D.new()
	var pts := PackedVector2Array()
	var r := radius_px * plate_scale
	for i in range(18):
		var a := float(i) * TAU / 18.0
		pts.append(center + Vector2(cos(a) * r * 1.15, sin(a) * r * 0.72))
	hole.polygon = pts
	hole.color = color
	holes.add_child(hole)

func _world(image_px: Vector2) -> Vector2:
	return origin + image_px * plate_scale

func _image(screen: Vector2) -> Vector2:
	return (screen - origin) / plate_scale

func _body(feet: Vector2) -> Vector2:
	return feet + Vector2(0, -feet_offset * plate_scale)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var best := ""
		var best_d := 90.0
		for name in spots:
			var d: float = _world(spots[name]).distance_to(event.position)
			if d < best_d:
				best_d = d
				best = name
		if best != "":
			walk_to(best)
			return
		# Otherwise a nearby click digs a hole in the hill and Pip steps into it.
		var feet: Vector2 = rabbit.position + Vector2(0, feet_offset * plate_scale)
		if feet.distance_to(event.position) < 160.0:
			dig_at_image(_image(event.position))

func _process(delta: float) -> void:
	if rabbit == null:
		return
	rabbit.position = rabbit.position.move_toward(target, 220.0 * delta)
