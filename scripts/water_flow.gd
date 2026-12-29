extends Polygon2D
## The moving water of a painted scene: rivers, streams, falls, the sea, the lake, the fountain, the well. One node covers all the water of one
## picture. It is a child of the picture, so it draws right over it and under everything that stands on it.
##
## data/water_areas.json says where the water is, by the picture's path: "wet" areas, "dry" things standing in them (stones, the dock, the boat), and
## "flow" points [x, y, right, down, waterfall] in picture pixels and pixels a second. A shape is a list of corners, or [x, y, half width, half height] for an
## ellipse. "look" sets the shader; open water (the lake, the sea) has "swell" and "glints" there, the sea "surf" too, and "wash" areas are the sand its waves run up.
## A picture without an entry has no moving water. (The two caves have their own water: shaders/cave_water.gdshader.)

const DATA := "res://data/water_areas.json"
const SHADER := "res://shaders/flowing_water.gdshader"
## Picture pixels to one mask pixel (which softens the shore a little), and to one flow pixel.
const MASK_STEP := 2
const FLOW_STEP := 16
const FLOW_STEP_SMALL := 4 # for water less than SMALL across, such as the barrel
const SMALL := 200.0
const SHORE_STEP := 8 # picture pixels to one pixel of the shore distance
const MAX_SPEED := 128.0

static var _areas: Dictionary = {}
static var _noise: ImageTexture


## Adds the moving water to the scene's picture, when its picture has any. Returns the node, or null.
static func add_to(scene: Node, picture_path: String) -> Polygon2D:
	var entry := area_of(picture_path)
	if entry.is_empty():
		return null
	for child in scene.get_children():
		if child is Sprite2D and child.texture != null and child.texture.resource_path == picture_path:
			var water: Polygon2D = load("res://scripts/water_flow.gd").new()
			water.setup(child.texture, entry)
			child.add_child(water)
			return water
	push_warning("[WaterFlow] No picture %s in %s" % [picture_path, scene.name])
	return null


static func area_of(picture_path: String) -> Dictionary:
	if _areas.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("[WaterFlow] Could not read %s" % DATA)
			return {}
		_areas = parsed.pictures
	return _areas.get(picture_path, {})


func setup(picture: Texture2D, entry: Dictionary) -> void:
	name = "WaterFlow"
	texture = picture
	var area := bounds(entry, picture.get_size())
	polygon = PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
	uv = polygon
	var look := ShaderMaterial.new()
	look.shader = load(SHADER)
	look.set_shader_parameter("mask", ImageTexture.create_from_image(mask_image(entry, area)))
	look.set_shader_parameter("flow", ImageTexture.create_from_image(flow_image(entry, area)))
	look.set_shader_parameter("noise", _noise_texture())
	if entry.get("look", {}).has("swell"):
		look.set_shader_parameter("shore", ImageTexture.create_from_image(shore_image(entry, area, picture.get_size())))
	look.set_shader_parameter("area_origin", area.position)
	look.set_shader_parameter("area_size", area.size)
	look.set_shader_parameter("max_speed", MAX_SPEED)
	for key in entry.get("look", {}):
		var value = entry.look[key]
		look.set_shader_parameter(key, Vector2(value[0], value[1]) if value is Array else float(value))
	material = look


## The rectangle around all the water, in whole mask and flow pixels.
static func bounds(entry: Dictionary, picture_size: Vector2) -> Rect2:
	var box := Rect2()
	for shape in entry.wet + entry.get("wash", []):
		for p in corners(shape):
			box = Rect2(p, Vector2.ZERO) if box == Rect2() else box.expand(p)
	box = box.grow(4.0).intersection(Rect2(Vector2.ZERO, picture_size))
	var step := FLOW_STEP_SMALL if maxf(box.size.x, box.size.y) < SMALL else FLOW_STEP
	var size := (box.size / step).ceil() * step
	return Rect2(box.position.floor(), size)


static func corners(shape: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if shape[0] is Array:
		for p in shape:
			out.append(Vector2(p[0], p[1]))
	else:
		for i in 28:
			out.append(Vector2(shape[0], shape[1]) + Vector2.from_angle(TAU * i / 28.0) * Vector2(shape[2], shape[3]))
	return out


## White where there is water.
static func mask_image(entry: Dictionary, area: Rect2) -> Image:
	var size := Vector2i(area.size / MASK_STEP)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for shape in entry.wet:
		_fill(image, corners(shape), area.position, Color.WHITE)
	for shape in entry.get("dry", []):
		_fill(image, corners(shape), area.position, Color.BLACK)
	return image


## How far each place is from the shore (red: in picture pixels, below 0 on land), and where waves may wash up (green).
static func shore_image(entry: Dictionary, area: Rect2, picture_size: Vector2) -> Image:
	var size := Vector2i(area.size / SHORE_STEP)
	var water := mask_image({"wet": entry.wet}, area) # rocks and boats standing in it are not the shore
	water.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	var sand := mask_image({"wet": entry.get("wash", [])}, area)
	sand.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	# The picture's own edge is not a shore: a cell across it is like its neighbour inside.
	var last := Vector2i(((picture_size - area.position) / SHORE_STEP).floor()) - Vector2i.ONE
	var inside := PackedFloat32Array()
	var outside := PackedFloat32Array()
	for y in size.y:
		for x in size.x:
			var share := water.get_pixel(mini(x, last.x), mini(y, last.y)).r
			inside.append(9999.0 if share > 0.99 else maxf(share - 0.5, 0.0) * SHORE_STEP)
			outside.append(9999.0 if share < 0.01 else maxf(0.5 - share, 0.0) * SHORE_STEP)
	_spread(inside, size)
	_spread(outside, size)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBF)
	for y in size.y:
		for x in size.x:
			var i := y * size.x + x
			image.set_pixel(x, y, Color(minf(inside[i], 2000.0) - minf(outside[i], 2000.0), sand.get_pixel(x, y).r, 0.0))
	return image


## Turns "0 at the shore" into the distance from it, in two sweeps over the picture.
static func _spread(far: PackedFloat32Array, size: Vector2i) -> void:
	const SIDE := float(SHORE_STEP)
	const CORNER := SHORE_STEP * 1.414
	for sweep in 2:
		var step := 1 if sweep == 0 else -1
		for j in size.y:
			var y := j if sweep == 0 else size.y - 1 - j
			for k in size.x:
				var x := k if sweep == 0 else size.x - 1 - k
				var i := y * size.x + x
				var best := far[i]
				if x - step >= 0 and x - step < size.x:
					best = minf(best, far[i - step] + SIDE)
				if y - step >= 0 and y - step < size.y:
					best = minf(best, far[i - step * size.x] + SIDE)
					if x - 1 >= 0:
						best = minf(best, far[i - step * size.x - 1] + CORNER)
					if x + 1 < size.x:
						best = minf(best, far[i - step * size.x + 1] + CORNER)
				far[i] = best


## Fills a shape row by row.
static func _fill(image: Image, points: PackedVector2Array, origin: Vector2, color: Color) -> void:
	for row in image.get_height():
		var y := origin.y + (row + 0.5) * MASK_STEP
		var cuts: Array[float] = []
		for i in points.size():
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			if (a.y <= y) != (b.y <= y):
				cuts.append(a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x))
		cuts.sort()
		for i in range(0, cuts.size() - 1, 2):
			var from := maxi(roundi((cuts[i] - origin.x) / MASK_STEP), 0)
			var to := mini(roundi((cuts[i + 1] - origin.x) / MASK_STEP), image.get_width())
			if to > from:
				image.fill_rect(Rect2i(from, row, to - from, 1), color)


## The current between the flow points: each place takes most from the points nearest to it.
static func flow_image(entry: Dictionary, area: Rect2) -> Image:
	var step := FLOW_STEP_SMALL if maxf(area.size.x, area.size.y) < SMALL else FLOW_STEP
	var size := Vector2i(area.size / step)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBF)
	for y in size.y:
		for x in size.x:
			var at := area.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * step
			var total := 0.0
			var sum := Vector3.ZERO
			for p in entry.flow:
				var near := 1.0 / pow(at.distance_squared_to(Vector2(p[0], p[1])) + 60.0, 2.0)
				total += near
				sum += Vector3(p[2], p[3], p[4] if p.size() > 4 else 0.0) * near
			sum /= total
			image.set_pixel(x, y, Color(sum.x / MAX_SPEED * 0.5 + 0.5, sum.y / MAX_SPEED * 0.5 + 0.5, sum.z))
	return image


## Soft random light, made once and shared: 128 by 128 pixels that repeat without a seam.
static func _noise_texture() -> ImageTexture:
	if _noise == null:
		var random := RandomNumberGenerator.new()
		random.seed = 7
		var image := Image.create(128, 128, false, Image.FORMAT_R8)
		for y in 128:
			for x in 128:
				image.set_pixel(x, y, Color(random.randf(), 0, 0))
		_noise = ImageTexture.create_from_image(image)
	return _noise
