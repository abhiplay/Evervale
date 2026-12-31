extends RefCounted
## Trees, rocks, pillars and other things in a scene's picture that Oliver can stand behind. Each is a cut-out of the picture
## (tools/cut_layers.gd, listed in data/scene_layers.json), sorted by its foot with the characters: it covers whoever stands
## higher up the picture than that. No class_name; load it by path.

const DATA := "res://data/scene_layers.json"
const ART := "res://assets/environments/layers/%s/%s.png"
const GROUP := "scene_layers"
const SOLIDS := "SceneLayerSolids"

static var _data := {}


static func all() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if typeof(parsed) == TYPE_DICTIONARY:
			parsed.erase("_note")
			_data = parsed
		else:
			push_error("[SceneLayers] Could not read %s" % DATA)
	return _data


## Puts the layers of a picture into its scene. picture: the name in the data file, when it is not that of the scene (the furnished house).
## Called again, it changes the old layers for the new ones.
static func apply(host: Node2D, picture := "") -> void:
	if picture == "":
		picture = host.scene_file_path.get_file().get_basename()
	for old in host._depth_root.get_children():
		if old.is_in_group(GROUP):
			host._depth_root.remove_child(old)
			old.queue_free()
	if host.has_node(SOLIDS):
		var old := host.get_node(SOLIDS)
		host.remove_child(old)
		old.queue_free()
	if not all().has(picture):
		return
	var body := StaticBody2D.new()
	body.name = SOLIDS
	for solid in all()[picture].get("solids", []):
		_add_solid(body, points(solid))
	for layer in all()[picture].layers:
		var outline := points(layer.outline)
		_add_layer(host, load(ART % [picture, layer.name]), layer, outline)
		if layer.get("solid", false):
			_add_solid(body, outline)
	if body.get_child_count() > 0:
		host.add_child(body)
	else:
		body.free()


static func _add_layer(host: Node2D, texture: Texture2D, layer: Dictionary, outline: PackedVector2Array) -> void:
	var box := cut_box(outline)
	var line := points(layer.get("sort", []))
	var wide := int(layer.get("slices", box.size.x if line.is_empty() else 10.0))
	for x in range(0, box.size.x, wide):
		var strip := Rect2(x, 0, mini(wide, box.size.x - x), box.size.y)
		var base := float(layer.base)
		if layer.has("slices"):
			base = foot(outline, box.position.x + x, strip.size.x)
		if not line.is_empty():
			base = height_on(line, box.position.x + x + strip.size.x / 2.0)
		var piece := Sprite2D.new()
		piece.name = "Layer_%s_%d" % [layer.name, x]
		piece.texture = texture
		piece.region_enabled = strip.size != Vector2(box.size)
		piece.region_rect = strip
		piece.centered = false
		piece.position = Vector2(box.position.x + x, base)
		piece.offset = Vector2(0, box.position.y - base)
		piece.add_to_group(GROUP)
		host._depth_root.add_child(piece)


## The lowest point of the outline between two uprights.
static func foot(outline: PackedVector2Array, left: float, wide: float) -> float:
	var strip := PackedVector2Array([Vector2(left, -4000), Vector2(left + wide, -4000), Vector2(left + wide, 4000), Vector2(left, 4000)])
	var low := -INF
	for part in Geometry2D.intersect_polygons(outline, strip):
		for p in part:
			low = maxf(low, p.y)
	return low


## The height of a back edge (points from left to right) at an upright. Two points with the same x are a step.
static func height_on(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if x >= line[i].x and x < line[i + 1].x:
			return lerpf(line[i].y, line[i + 1].y, (x - line[i].x) / (line[i + 1].x - line[i].x))
	return line[0].y if x < line[0].x else line[-1].y


## The part of the picture a cut-out holds: the box of its outline, a pixel wider on every side.
static func cut_box(outline: PackedVector2Array) -> Rect2i:
	var r := Rect2(outline[0], Vector2.ZERO)
	for p in outline:
		r = r.expand(p)
	return Rect2i(r.grow(1))


static func points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in list:
		out.append(Vector2(p[0], p[1]))
	return out


static func _add_solid(body: StaticBody2D, outline: PackedVector2Array) -> void:
	var shape := CollisionPolygon2D.new()
	shape.polygon = outline
	body.add_child(shape)
