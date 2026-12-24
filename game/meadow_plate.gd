extends Node2D
## Meadow Hill level plate. The storybook cutaway is the place;
## the dig grid gets mapped onto these rooms next.

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.93, 0.90, 0.84)
	bg.size = Vector2(1280, 720)
	bg.z_index = -10
	add_child(bg)
	var tex: Texture2D = load("res://art/levels/meadow_hill.png")
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = true
	# Fit the square plate inside the 16:9 window.
	var scale := 680.0 / float(tex.get_height())
	spr.scale = Vector2(scale, scale)
	spr.position = Vector2(640, 360)
	add_child(spr)
	await get_tree().create_timer(0.6).timeout
	await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		print("PLATE FAILED")
		get_tree().quit(1)
		return
	img.save_png("/tmp/wtb_plate.png")
	print("PLATE saved ", img.get_width(), "x", img.get_height())
	get_tree().quit()
