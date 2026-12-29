extends "res://scripts/exterior_home.gd"
## What the top-down scenes by the water share (lighthouse_front.gd, beach.gd, viewpoint.gd, lake.gd and its blocks). Shores, cliffs and boats are not straight, so
## the collision data has, besides the usual "solids":
## "walk": the outline of the walkable ground; everything outside it is solid;
## "shapes": the outlines of things standing inside it, each {"id", "points"}.

## Tall things Oliver can stand behind, cut out of the picture and drawn over him: {"name", "outline"} in picture pixels.
var TALL: Array[Dictionary] = []


func _build_ground() -> void:
	super()
	for thing in TALL:
		var outline := PackedVector2Array(thing.outline)
		var base := 0.0
		for p in outline:
			base = maxf(base, p.y)
		# Sorted by its base line with the characters: it covers whoever stands higher up the picture than its foot.
		var cutout := Polygon2D.new()
		cutout.name = thing.name
		cutout.texture = load(PICTURE_PATH)
		cutout.position = Vector2(0, base)
		cutout.polygon = Transform2D(0.0, Vector2(0, -base)) * outline
		cutout.uv = outline
		_depth_root.add_child(cutout)


func _build_collisions() -> void:
	super()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(COLLISION_DATA))
	var walk := _points(data.walk)
	var body := StaticBody2D.new()
	body.name = "Outside"
	add_child(body)
	# The ground is cut away from two halves of the picture, so that neither piece has a hole in it.
	var middle := roundf(walk[0].x + 40.0)
	for half in [Rect2(-60, -60, middle + 60, IMAGE_SIZE.y + 120), Rect2(middle, -60, IMAGE_SIZE.x + 60 - middle, IMAGE_SIZE.y + 120)]:
		var box := PackedVector2Array([half.position, Vector2(half.end.x, half.position.y), half.end, Vector2(half.position.x, half.end.y)])
		for piece in Geometry2D.clip_polygons(box, walk):
			_add_solid(body, piece)
	for shape in data.get("shapes", []):
		_add_solid(body, _points(shape.points))


func _add_solid(body: StaticBody2D, outline: PackedVector2Array) -> void:
	var shape := CollisionPolygon2D.new()
	shape.polygon = outline
	body.add_child(shape)


func _points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in list:
		out.append(Vector2(p[0], p[1]))
	return out
