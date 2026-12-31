extends SceneTree
## Draws two papers of the side quests: Amelia's star drawing (S12; the same three pictures as scripts/ui/star_drawing.gd) and Nora's plant notes (S10).
## Needs a window, not --headless. Run: Godot --path . -s res://tools/draw_quest_papers.gd

const PAPER := Color("#ecd9ad")
const INK := Color("#2b2438")
const EDGE := Color("#8a6638")
var _shapes: Array
var _pictures := {} # kept until the sheet is drawn


func _initialize() -> void:
	await process_frame
	_shapes = load("res://scripts/ui/star_drawing.gd").SHAPES
	await _paper(Vector2i(1000, 700), _stars, ["star_drawing_large", "star_drawing"])
	await _paper(Vector2i(600, 720), _notes, ["nora_notes"])
	quit()


func _paper(size: Vector2i, draw: Callable, names: Array) -> void:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sheet := Control.new()
	sheet.size = size
	sheet.draw.connect(draw.bind(sheet))
	view.add_child(sheet)
	for i in 4:
		await process_frame
	var picture := view.get_texture().get_image()
	for name in names:
		var out := picture.duplicate() as Image
		if not name.ends_with("_large"): # an icon: 384 x 384
			var fit := 364.0 / maxf(size.x, size.y)
			out.resize(int(size.x * fit), int(size.y * fit), Image.INTERPOLATE_LANCZOS)
			out.convert(Image.FORMAT_RGBA8)
			var icon := Image.create(384, 384, false, Image.FORMAT_RGBA8)
			icon.blit_rect(out, Rect2i(Vector2i.ZERO, out.get_size()), (Vector2i(384, 384) - out.get_size()) / 2)
			out = icon
		out.save_png("res://assets/items/%s.png" % name)
		print("%s %s" % [name, out.get_size()])
	view.queue_free()


## A sheet with an uneven edge, a little darker towards its rim.
func _sheet(on: Control) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var size := on.size
	var edge := PackedVector2Array()
	for side in 4:
		for i in 24:
			var along := i / 24.0
			var inset := 14.0 + random.randf() * 5.0
			edge.append([Vector2(lerpf(14, size.x - 14, along), inset), Vector2(size.x - inset, lerpf(14, size.y - 14, along)),
					Vector2(lerpf(size.x - 14, 14, along), size.y - inset), Vector2(inset, lerpf(size.y - 14, 14, along))][side])
	on.draw_colored_polygon(edge, PAPER)
	for i in 260:
		on.draw_circle(Vector2(random.randf_range(30, size.x - 30), random.randf_range(30, size.y - 30)), random.randf_range(1, 3), Color(EDGE, 0.08))
	edge.append(edge[0])
	on.draw_polyline(edge, Color(EDGE, 0.25), 16.0, true)
	on.draw_polyline(edge, Color("#3a2614"), 5.0, true)


func _stars(on: Control) -> void:
	_sheet(on)
	var font := UiKit.italic_font()
	var at := func(star) -> Vector2: return Vector2(20 + star[0], 90 + star[1])
	for shape in _shapes:
		var stars: Array = shape.stars
		var middle := 0.0
		var low := 0.0
		for i in stars.size():
			var here: Vector2 = at.call(stars[i])
			middle += here.x / stars.size()
			low = maxf(low, here.y)
			if i > 0:
				on.draw_line(at.call(stars[i - 1]), here, Color(INK, 0.55), 3.0, true)
				on.draw_line(at.call(stars[i - 1]) + Vector2(1.5, 2), here + Vector2(-1, 1.5), Color(INK, 0.2), 2.0, true)
		for star in stars:
			var here: Vector2 = at.call(star)
			on.draw_circle(here, 7.0, PAPER)
			for turn in 4:
				var way := Vector2.from_angle(PI * turn / 4.0) * (15.0 if turn % 2 == 0 else 8.0)
				on.draw_line(here - way, here + way, INK, 3.0, true)
		on.draw_string(font, Vector2(middle - 150, low + 62), shape.name, HORIZONTAL_ALIGNMENT_CENTER, 300, 34, INK)
	on.draw_string(font, Vector2(0, 92), "The sky over the camp", HORIZONTAL_ALIGNMENT_CENTER, on.size.x, 40, INK)


func _notes(on: Control) -> void:
	_sheet(on)
	var font := UiKit.italic_font()
	on.draw_string(font, Vector2(0, 88), "River plants", HORIZONTAL_ALIGNMENT_CENTER, on.size.x, 46, INK)
	var plants := ["marigold", "lily", "cress", "forget", "fern"]
	for i in plants.size():
		var picture: Texture2D = load("res://assets/environments/quests/plant_%s.png" % plants[i])
		_pictures[plants[i]] = picture
		var fit := 108.0 / picture.get_height()
		var y := 118.0 + i * 114.0
		on.draw_texture_rect(picture, Rect2(Vector2(60, y), picture.get_size() * fit), false)
		for line in 3:
			var points := PackedVector2Array()
			for step in 30:
				points.append(Vector2(220 + step * (10.5 if line < 2 else 7.0), y + 28 + line * 28 + sin(step * 1.9 + line + i) * 4.0))
			on.draw_polyline(points, Color(INK, 0.8), 3.5, true)
