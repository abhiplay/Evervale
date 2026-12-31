extends SceneTree
## Puts together the workbench of The Forgotten Shed from paintings the game has: a plain table, the journal, the old photograph, and a pressed
## flower on a sheet of old paper.   godot --path . -s res://tools/make_shed_bench.gd     (not headless: it is drawn on the graphics card)
const OUT := "res://assets/environments/garden/shed_bench.png"
const SIZE := Vector2i(300, 200)


func _picture(path: String) -> Image:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGBA8)
	return image


func _sheet(image: Image) -> ImageTexture:
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _initialize() -> void:
	await process_frame
	# The table without the radio: the clean boards at its left end, over and over. Old wood that has stood outside.
	var table := _picture("res://assets/environments/layers/HomeFloor1/coffee_table.png")
	for y in range(8, 106):
		for x in range(36, 122):
			var k := (x - 36) % 56
			table.set_pixel(x, y, table.get_pixel(8 + (k if k < 28 else 55 - k), y))
	for y in table.get_height():
		for x in table.get_width():
			var c := table.get_pixel(x, y)
			var l := c.get_luminance()
			table.set_pixel(x, y, Color(lerpf(l, c.r, 0.45) * 1.05, lerpf(l, c.g, 0.55) * 0.98, lerpf(l, c.b, 0.6) * 0.85, c.a))
	var paper := _picture("res://assets/items/journal_april_page.png").get_region(Rect2i(20, 130, 265, 170))
	var flower := _picture("res://assets/environments/woodland/props/plant_hearthroot.png")
	for y in flower.get_height():
		for x in flower.get_width():
			var c := flower.get_pixel(x, y)
			var l := c.get_luminance()
			flower.set_pixel(x, y, Color(lerpf(l, c.r, 0.55), lerpf(l, c.g, 0.5) * 0.9, lerpf(l, c.b, 0.5) * 0.75, c.a))
	var parts := {"table": _sheet(table), "paper": _sheet(paper), "flower": _sheet(flower),
		"journal": _sheet(_picture("res://assets/items/journal_cover.png")), "photo": _sheet(_picture("res://assets/items/ph01_front.png"))}
	var view := SubViewport.new()
	view.size = SIZE
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var canvas := Node2D.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	view.add_child(canvas)
	canvas.draw.connect(func():
		# Seen from slightly above: the top is flatter than it was painted, the legs a little longer.
		canvas.draw_texture_rect_region(parts.table, Rect2(6, 122, 288, 72), Rect2(0, 104, 158, 24))
		canvas.draw_texture_rect_region(parts.table, Rect2(6, 6, 288, 117), Rect2(0, 0, 158, 104))
		for thing in [["journal", Vector2(60, 62), Vector2(68, 86), -0.12], ["photo", Vector2(148, 64), Vector2(104, 74), 0.07], ["paper", Vector2(238, 63), Vector2(72, 84), 0.1], ["flower", Vector2(238, 62), Vector2(52, 70), 0.1]]:
			var area := Rect2(-thing[2] / 2.0, thing[2])
			if thing[0] != "flower":
				canvas.draw_set_transform(thing[1] + Vector2(3, 4), thing[3])
				canvas.draw_texture_rect(parts[thing[0]], area, false, Color(0, 0, 0, 0.4))
			canvas.draw_set_transform(thing[1], thing[3])
			canvas.draw_texture_rect(parts[thing[0]], area, false)
		canvas.draw_set_transform(Vector2.ZERO))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var result := view.get_texture().get_image()
	result.convert(Image.FORMAT_RGBA8)
	result.fix_alpha_edges()
	result.save_png(ProjectSettings.globalize_path(OUT))
	quit()
