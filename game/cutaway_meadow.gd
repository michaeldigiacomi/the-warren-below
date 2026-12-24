extends Node
## Meadow Hill as a storybook cutaway: one hill, carved rooms, water,
## timber, crystals, and Pip. This is a level view, not the cell grid.

var root: Node2D
var tex := {}

func _ready() -> void:
	_load_textures()
	root = Node2D.new()
	add_child(root)
	_sky()
	_hill()
	_rooms()
	_timber()
	_water()
	_wheel()
	_crystals()
	_props()
	_rabbit()
	await get_tree().create_timer(1.0).timeout
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		print("CUTAWAY FAILED: null image")
		get_tree().quit(1)
		return
	img.save_png("/tmp/wtb_cutaway.png")
	print("CUTAWAY saved ", img.get_width(), "x", img.get_height())
	get_tree().quit()

func _load_textures() -> void:
	var names := {
		"rabbit": "res://art/chars/rabbit_idle.png",
		"lantern": "res://art/deployables/ai_lantern.png",
		"ladder": "res://art/deployables/ai_ladder.png",
		"light": "res://art/fx/ai_light.png",
	}
	for k in names:
		if ResourceLoader.exists(names[k]):
			tex[k] = load(names[k])

func _sky() -> void:
	var bands := [
		Color(0.62, 0.78, 0.90),
		Color(0.73, 0.84, 0.90),
		Color(0.86, 0.88, 0.78),
		Color(0.96, 0.90, 0.72),
	]
	for i in range(bands.size()):
		_rect(Vector2(0, i * 48), Vector2(1280, 52), bands[i], -100)
	# sun
	_disc(Vector2(980, 70), 36, Color(1.0, 0.96, 0.75), -90)
	_glow(Vector2(980, 70), Color(1.0, 0.95, 0.8), 2.2, 7.0, -89)
	# far trees
	for x in [40, 160, 300, 1080, 1180]:
		_tree(Vector2(x, 168), -80)

func _hill() -> void:
	# dirt mass
	var dirt := PackedVector2Array([
		Vector2(0, 210), Vector2(80, 188), Vector2(180, 176),
		Vector2(320, 168), Vector2(520, 160), Vector2(760, 172),
		Vector2(980, 158), Vector2(1140, 176), Vector2(1280, 168),
		Vector2(1280, 720), Vector2(0, 720),
	])
	_poly(dirt, Color(0.55, 0.38, 0.24), -20)
	# deeper shade at the bottom
	_rect(Vector2(0, 560), Vector2(1280, 160), Color(0.42, 0.28, 0.18, 0.55), -19)
	# grass cap
	var grass := PackedVector2Array([
		Vector2(0, 210), Vector2(80, 188), Vector2(180, 176),
		Vector2(320, 168), Vector2(520, 160), Vector2(760, 172),
		Vector2(980, 158), Vector2(1140, 176), Vector2(1280, 168),
		Vector2(1280, 148), Vector2(1140, 150), Vector2(980, 136),
		Vector2(760, 148), Vector2(520, 138), Vector2(320, 146),
		Vector2(180, 154), Vector2(80, 166), Vector2(0, 186),
	])
	_poly(grass, Color(0.45, 0.62, 0.28), -18)
	# flowers
	for p in [Vector2(120, 160), Vector2(210, 150), Vector2(640, 142), Vector2(900, 140), Vector2(1100, 150)]:
		_disc(p, 4, Color(0.95, 0.82, 0.35), -16)
		_disc(p + Vector2(10, 4), 3, Color(0.92, 0.55, 0.55), -16)

func _grass_y(x: float) -> float:
	return 168 + 12 * sin(x * 0.012) + 6 * sin(x * 0.03)

func _rooms() -> void:
	# One warren: rounded cuts with a lighter dug-face rim, then a dark interior.
	_cave(_blob(Vector2(270, 205), 55, 34, 14, 11), 7)
	_cave(_blob(Vector2(360, 305), 230, 62, 18, 12), 10)
	_cave(_blob(Vector2(340, 440), 210, 52, 16, 13), 9)
	_cave(_blob(Vector2(860, 385), 230, 78, 18, 14), 10)
	_cave(_blob(Vector2(250, 600), 190, 95, 18, 15), 10)
	_cave(_blob(Vector2(930, 600), 270, 95, 20, 16), 11)
	# shafts and passages joining them
	_cave(_blob(Vector2(270, 250), 22, 40, 10, 21), 5)
	_cave(_blob(Vector2(620, 345), 70, 28, 12, 22), 6)
	_cave(_blob(Vector2(340, 370), 18, 36, 10, 23), 5)
	_cave(_blob(Vector2(760, 500), 24, 55, 10, 24), 6)
	# roots in the dirt
	_line([Vector2(200, 190), Vector2(180, 240), Vector2(210, 280)], Color(0.35, 0.24, 0.14), 2.0, -15)
	_line([Vector2(700, 175), Vector2(720, 230), Vector2(690, 270)], Color(0.35, 0.24, 0.14), 2.0, -15)
	_line([Vector2(1040, 170), Vector2(1060, 220)], Color(0.35, 0.24, 0.14), 2.0, -15)

func _blob(c: Vector2, rx: float, ry: float, n: int, seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pts := PackedVector2Array()
	for i in range(n):
		var a := float(i) * TAU / float(n)
		var j := rng.randf_range(0.90, 1.06)
		pts.append(c + Vector2(cos(a) * rx * j, sin(a) * ry * j))
	return pts

func _cave(pts: PackedVector2Array, inset: float) -> void:
	_poly(pts, Color(0.64, 0.46, 0.30), 1)
	var c := Vector2.ZERO
	for p: Vector2 in pts:
		c += p
	c /= float(pts.size())
	var inner := PackedVector2Array()
	for p: Vector2 in pts:
		var d: Vector2 = p - c
		var len: float = max(d.length(), 1.0)
		inner.append(p - d / len * inset)
	_poly(inner, Color(0.29, 0.18, 0.12), 2)

func _timber() -> void:
	var wood := Color(0.55, 0.38, 0.22)
	var dark := Color(0.32, 0.20, 0.12)
	# entrance hatch
	_rect(Vector2(236, 168), Vector2(78, 10), dark, 6)
	_rect(Vector2(248, 160), Vector2(54, 12), wood, 6)
	# gallery posts + beam
	for x in [190, 340, 500]:
		_rect(Vector2(x, 250), Vector2(14, 110), wood, 5)
		_rect(Vector2(x - 4, 248), Vector2(22, 8), dark, 6)
	_rect(Vector2(170, 246), Vector2(360, 12), wood, 6)
	# ladder down from gallery to water
	_ladder(Vector2(430, 360), 90)
	# platform under the rabbit
	_rect(Vector2(700, 400), Vector2(280, 14), wood, 6)
	_rect(Vector2(720, 414), Vector2(12, 70), wood, 5)
	_rect(Vector2(940, 414), Vector2(12, 70), wood, 5)
	# ladder from platform to pool
	_ladder(Vector2(990, 414), 150)
	# den posts
	_rect(Vector2(120, 520), Vector2(12, 150), wood, 5)
	_rect(Vector2(300, 530), Vector2(12, 140), wood, 5)
	# hanging lanterns drawn as sprites
	_lantern(Vector2(260, 270))
	_lantern(Vector2(150, 540))
	_lantern(Vector2(860, 360))

func _ladder(at: Vector2, height: float) -> void:
	var wood := Color(0.48, 0.32, 0.18)
	_rect(at, Vector2(6, height), wood, 7)
	_rect(at + Vector2(22, 0), Vector2(6, height), wood, 7)
	var y := 8.0
	while y < height - 4:
		_rect(at + Vector2(0, y), Vector2(28, 4), wood, 7)
		y += 16

func _lantern(at: Vector2) -> void:
	_rect(at + Vector2(-1, -16), Vector2(2, 10), Color(0.25, 0.16, 0.1), 8)
	_rect(at + Vector2(-6, -6), Vector2(12, 14), Color(0.35, 0.22, 0.12), 8)
	_rect(at + Vector2(-4, -4), Vector2(8, 8), Color(1.0, 0.78, 0.35), 9)
	_disc(at + Vector2(0, 6), 14, Color(1.0, 0.72, 0.3, 0.28), 7)

func _water() -> void:
	# upper channel, sitting in the mid cut
	_poly(PackedVector2Array([
		Vector2(170, 448), Vector2(500, 436), Vector2(520, 468),
		Vector2(190, 478),
	]), Color(0.25, 0.70, 0.76), 4)
	_line([Vector2(185, 452), Vector2(340, 444), Vector2(490, 450)], Color(0.88, 0.98, 0.99), 3.0, 5)
	# stone lip
	_poly(PackedVector2Array([
		Vector2(500, 430), Vector2(545, 428), Vector2(548, 458), Vector2(498, 462),
	]), Color(0.45, 0.42, 0.40), 5)
	# the fall: stacked ribbons, not one slab
	var x := 512.0
	var y := 456.0
	for i in range(12):
		var w := 16.0 + sin(float(i) * 0.9) * 5.0
		var lean := sin(float(i) * 0.7) * 3.0
		var col: Color = Color(0.72, 0.94, 0.97) if i % 2 == 0 else Color(0.32, 0.74, 0.82)
		_poly(PackedVector2Array([
			Vector2(x + lean, y),
			Vector2(x + w + lean, y + 1),
			Vector2(x + w - 2 + lean, y + 14),
			Vector2(x - 1 + lean, y + 12),
		]), col, 5)
		if i % 3 == 0:
			_disc(Vector2(x + w * 0.5, y + 13), 3.5, Color(0.92, 0.98, 1.0), 6)
		x += 6.0
		y += 12.0
	# splash where it hits the wheel basin
	_disc(Vector2(590, 600), 10, Color(0.85, 0.96, 0.98, 0.85), 6)
	_disc(Vector2(575, 608), 6, Color(0.9, 0.98, 1.0, 0.7), 6)
	# lower pool
	_poly(PackedVector2Array([
		Vector2(700, 600), Vector2(1160, 586), Vector2(1175, 675),
		Vector2(720, 688),
	]), Color(0.20, 0.62, 0.72), 4)
	_line([Vector2(740, 608), Vector2(940, 598), Vector2(1120, 608)], Color(0.82, 0.95, 0.97), 3.0, 5)

func _wheel() -> void:
	var c := Vector2(610, 500)
	var wood := Color(0.42, 0.27, 0.15)
	_disc(c, 54, wood, 6)
	_disc(c, 40, Color(0.30, 0.20, 0.13), 7)
	_disc(c, 10, Color(0.55, 0.38, 0.22), 8)
	for i in range(8):
		var a := i * TAU / 8.0
		_line([c, c + Vector2(cos(a), sin(a)) * 50], Color(0.48, 0.32, 0.18), 4.0, 8)
	# axle post
	_rect(Vector2(600, 360), Vector2(16, 150), Color(0.40, 0.26, 0.16), 5)

func _crystals() -> void:
	_cluster(Vector2(100, 640), 0.9)
	_cluster(Vector2(150, 670), 0.5)
	_cluster(Vector2(1040, 340), 0.7)
	_cluster(Vector2(1140, 640), 1.0)
	_cluster(Vector2(1080, 670), 0.55)

func _cluster(at: Vector2, scale: float) -> void:
	var cols := [Color(0.55, 0.45, 0.95), Color(0.75, 0.65, 1.0), Color(0.45, 0.35, 0.85)]
	for i in range(4):
		var h := (28 + i * 8) * scale
		var x := at.x + (i - 1.5) * 10 * scale
		_poly(PackedVector2Array([
			Vector2(x, at.y - h),
			Vector2(x + 7 * scale, at.y),
			Vector2(x - 7 * scale, at.y),
		]), cols[i % 3], 6)
	_glow(at + Vector2(0, -10), Color(0.65, 0.55, 1.0), 1.1, 3.5, 6)

func _props() -> void:
	# den table
	_rect(Vector2(180, 640), Vector2(90, 8), Color(0.45, 0.30, 0.18), 6)
	_rect(Vector2(190, 648), Vector2(8, 28), Color(0.38, 0.24, 0.14), 6)
	_rect(Vector2(252, 648), Vector2(8, 28), Color(0.38, 0.24, 0.14), 6)
	# barrels
	_disc(Vector2(360, 650), 16, Color(0.42, 0.28, 0.16), 6)
	_rect(Vector2(344, 642), Vector2(32, 4), Color(0.25, 0.16, 0.10), 7)
	_disc(Vector2(1040, 430), 14, Color(0.40, 0.26, 0.15), 6)
	# basket
	_poly(PackedVector2Array([
		Vector2(140, 660), Vector2(175, 660), Vector2(168, 688), Vector2(148, 688),
	]), Color(0.62, 0.48, 0.28), 6)
	# surface winch
	_rect(Vector2(1000, 130), Vector2(70, 8), Color(0.42, 0.28, 0.16), 3)
	_rect(Vector2(1008, 110), Vector2(8, 28), Color(0.36, 0.22, 0.12), 3)
	_rect(Vector2(1054, 110), Vector2(8, 28), Color(0.36, 0.22, 0.12), 3)
	_disc(Vector2(1035, 108), 10, Color(0.50, 0.34, 0.18), 4)

func _rabbit() -> void:
	var at := Vector2(820, 360)
	if tex.has("rabbit"):
		var s := Sprite2D.new()
		s.texture = tex["rabbit"]
		s.position = at
		s.scale = Vector2(0.42, 0.42)
		s.z_index = 12
		root.add_child(s)
	else:
		_disc(at, 18, Color(0.96, 0.94, 0.90), 12)
	# lantern in paw
	_lantern(at + Vector2(28, 18))
	_glow(at, Color(1.0, 0.9, 0.7), 1.4, 4.5, 11)

func _tree(at: Vector2, z: int) -> void:
	_rect(at + Vector2(-4, -10), Vector2(8, 28), Color(0.35, 0.24, 0.14), z)
	_disc(at + Vector2(0, -28), 22, Color(0.28, 0.46, 0.22), z)
	_disc(at + Vector2(-16, -16), 14, Color(0.33, 0.52, 0.24), z)
	_disc(at + Vector2(16, -18), 14, Color(0.30, 0.48, 0.22), z)

func _rect(at: Vector2, size: Vector2, color: Color, z: int) -> void:
	var r := ColorRect.new()
	r.position = at
	r.size = size
	r.color = color
	r.z_index = z
	root.add_child(r)

func _poly(pts: PackedVector2Array, color: Color, z: int) -> void:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = color
	p.z_index = z
	root.add_child(p)

func _disc(at: Vector2, radius: float, color: Color, z: int) -> void:
	var pts := PackedVector2Array()
	var n := 20
	for i in range(n):
		var a := i * TAU / n
		pts.append(at + Vector2(cos(a), sin(a)) * radius)
	_poly(pts, color, z)

func _line(pts: Array, color: Color, width: float, z: int) -> void:
	var l := Line2D.new()
	l.width = width
	l.default_color = color
	l.z_index = z
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	var packed := PackedVector2Array()
	for p in pts:
		packed.append(p)
	l.points = packed
	root.add_child(l)

func _glow(at: Vector2, color: Color, energy: float, scale: float, z: int) -> void:
	# Soft disc only. PointLight2D on this texture washes the whole hill out.
	_disc(at, 10.0 * scale * 0.35, Color(color.r, color.g, color.b, 0.35), z)
