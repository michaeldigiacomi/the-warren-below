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
	# entrance hollow under the grass
	_poly(PackedVector2Array([
		Vector2(230, 176), Vector2(310, 176), Vector2(330, 210),
		Vector2(320, 250), Vector2(250, 248), Vector2(214, 210),
	]), Color(0.28, 0.18, 0.12), 1)
	# upper gallery
	_poly(PackedVector2Array([
		Vector2(150, 250), Vector2(560, 236), Vector2(620, 270),
		Vector2(600, 360), Vector2(180, 372), Vector2(120, 310),
	]), Color(0.33, 0.22, 0.15), 1)
	# mid water cut
	_poly(PackedVector2Array([
		Vector2(160, 390), Vector2(560, 378), Vector2(600, 470),
		Vector2(180, 490), Vector2(130, 440),
	]), Color(0.30, 0.20, 0.14), 1)
	# right platform alcove
	_poly(PackedVector2Array([
		Vector2(640, 300), Vector2(1040, 286), Vector2(1100, 340),
		Vector2(1080, 470), Vector2(660, 486), Vector2(600, 400),
	]), Color(0.34, 0.23, 0.16), 1)
	# lower left den
	_poly(PackedVector2Array([
		Vector2(70, 500), Vector2(430, 490), Vector2(470, 560),
		Vector2(440, 680), Vector2(90, 690), Vector2(40, 580),
	]), Color(0.26, 0.16, 0.11), 1)
	# lower pool
	_poly(PackedVector2Array([
		Vector2(620, 500), Vector2(1180, 488), Vector2(1240, 560),
		Vector2(1200, 700), Vector2(640, 690), Vector2(580, 580),
	]), Color(0.22, 0.16, 0.12), 1)
	# connectors so the rooms read as one warren, not separate holes
	_poly(PackedVector2Array([
		Vector2(300, 250), Vector2(340, 250), Vector2(330, 200), Vector2(290, 200),
	]), Color(0.30, 0.20, 0.13), 1)
	_poly(PackedVector2Array([
		Vector2(560, 300), Vector2(680, 320), Vector2(680, 360), Vector2(560, 350),
	]), Color(0.32, 0.21, 0.14), 1)
	_poly(PackedVector2Array([
		Vector2(300, 360), Vector2(340, 360), Vector2(340, 400), Vector2(300, 400),
	]), Color(0.31, 0.20, 0.14), 1)
	_poly(PackedVector2Array([
		Vector2(700, 470), Vector2(760, 470), Vector2(760, 590), Vector2(700, 590),
	]), Color(0.28, 0.18, 0.12), 1)
	# roots in the dirt
	_line([Vector2(200, 190), Vector2(180, 240), Vector2(210, 280)], Color(0.35, 0.24, 0.14), 2.0, -15)
	_line([Vector2(700, 175), Vector2(720, 230), Vector2(690, 270)], Color(0.35, 0.24, 0.14), 2.0, -15)
	_line([Vector2(1040, 170), Vector2(1060, 220)], Color(0.35, 0.24, 0.14), 2.0, -15)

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
	# upper channel
	_poly(PackedVector2Array([
		Vector2(180, 430), Vector2(520, 418), Vector2(540, 470),
		Vector2(200, 478),
	]), Color(0.25, 0.72, 0.78), 4)
	# lip / fall
	_poly(PackedVector2Array([
		Vector2(520, 430), Vector2(560, 424), Vector2(575, 560),
		Vector2(545, 575), Vector2(520, 470),
	]), Color(0.45, 0.86, 0.90), 4)
	# foam
	_line([Vector2(190, 436), Vector2(360, 428), Vector2(510, 434)], Color(0.85, 0.97, 0.98), 3.0, 5)
	# lower pool
	_poly(PackedVector2Array([
		Vector2(660, 590), Vector2(1160, 575), Vector2(1180, 680),
		Vector2(680, 688),
	]), Color(0.20, 0.62, 0.72), 4)
	_line([Vector2(700, 600), Vector2(900, 590), Vector2(1120, 598)], Color(0.80, 0.95, 0.97), 3.0, 5)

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
