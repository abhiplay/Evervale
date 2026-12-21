extends SceneTree
## Draws the four placeholder icons for the garden quest: assets/items/garden_*.png (128x128). Run once:
## Godot --headless --path . -s res://scripts/gen_garden_icons.gd
func _disc(img: Image, c: Vector2, r: float, col: Color) -> void:
	for y in range(int(c.y - r) - 1, int(c.y + r) + 2):
		for x in range(int(c.x - r) - 1, int(c.x + r) + 2):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() and Vector2(x, y).distance_to(c) <= r:
				img.set_pixel(x, y, col)
func _box(img: Image, r: Rect2i, col: Color) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			img.set_pixel(x, y, col)
func _new() -> Image:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img
func _stem(img: Image) -> void:
	_box(img, Rect2i(62, 60, 5, 60), Color("#3f7a3a"))
	_disc(img, Vector2(50, 92), 12, Color("#4f9a45"))
	_disc(img, Vector2(80, 82), 12, Color("#4f9a45"))
func _initialize() -> void:
	var out := "res://assets/items/"
	var img := _new()
	_stem(img)
	for p in [Vector2(64, 38), Vector2(44, 52), Vector2(84, 52)]:
		_disc(img, p, 17, Color("#4a6fd8"))
		_disc(img, p + Vector2(0, 6), 8, Color("#9db6ff"))
	img.save_png(out + "garden_bluebell.png")
	img = _new()
	_stem(img)
	for i in 8:
		_disc(img, Vector2(64, 40) + Vector2.from_angle(i * TAU / 8.0) * 20.0, 11, Color("#f7f3ea"))
	_disc(img, Vector2(64, 40), 11, Color("#f2c53a"))
	img.save_png(out + "garden_daisy.png")
	img = _new()
	_stem(img)
	for k in [Vector2(64, 20), Vector2(48, 34), Vector2(80, 34)]:
		for j in 5:
			_disc(img, k + Vector2(0, j * 11), 7, Color("#8a63c9"))
	img.save_png(out + "garden_lavender.png")
	img = _new()
	_box(img, Rect2i(34, 52, 56, 50), Color("#6f8896"))
	_box(img, Rect2i(34, 52, 56, 8), Color("#8fa6b3"))
	_box(img, Rect2i(88, 62, 30, 6), Color("#6f8896"))
	_disc(img, Vector2(122, 60), 7, Color("#8fa6b3"))
	_box(img, Rect2i(28, 66, 8, 22), Color("#566b78"))
	for t in 12:
		_disc(img, Vector2(52 - t * 0.5 + 6, 44 - sin(t / 11.0 * PI) * 18.0), 3, Color("#566b78"))
	img.save_png(out + "garden_watering_can.png")
	print("icons written")
	quit()
