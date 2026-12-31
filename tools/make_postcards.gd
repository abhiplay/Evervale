extends SceneTree
## Makes the picture postcards of the side quest Lost Postcards from the game's own scenes: a piece of each picture, a little faded, on a
## cream card. godot --headless --path . -s res://tools/make_postcards.gd      -> assets/items/postcards/<name>.png

## Name, picture, the piece of it (3 : 2).
const CARDS := [["viewpoint", "lighthouse_front", Rect2i(700, 0, 780, 520)], ["lake", "lake_ne", Rect2i(150, 150, 900, 600)], ["college", "college", Rect2i(350, 0, 930, 620)], ["beach", "beach", Rect2i(400, 60, 960, 640)]]
const SIZE := Vector2i(900, 600)
const BORDER := 34


func _initialize() -> void:
	for card in CARDS:
		var picture := (load("res://assets/environments/%s.png" % card[1]) as Texture2D).get_image()
		picture.convert(Image.FORMAT_RGBA8)
		picture = picture.get_region(card[2])
		picture.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		for y in SIZE.y:
			for x in SIZE.x:
				var c := picture.get_pixel(x, y)
				var grey := c.get_luminance()
				picture.set_pixel(x, y, c.lerp(Color(grey * 1.05 + 0.08, grey * 0.95 + 0.06, grey * 0.75 + 0.04), 0.38))
		var whole := Image.create(SIZE.x + BORDER * 2, SIZE.y + BORDER * 2, false, Image.FORMAT_RGBA8)
		whole.fill(Color("#f3e7cc"))
		whole.blit_rect(picture, Rect2i(Vector2i.ZERO, SIZE), Vector2i(BORDER, BORDER))
		whole.save_png("res://assets/items/postcards/%s.png" % card[0])
	quit()
