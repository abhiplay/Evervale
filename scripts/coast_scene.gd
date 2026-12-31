extends "res://scripts/exterior_home.gd"
## What the top-down scenes by the water share (lighthouse_front.gd, beach.gd, viewpoint.gd, lake.gd and its blocks). Shores, cliffs and boats are not straight, so
## the collision data has, besides the usual "solids":
## "walk": the outline of the walkable ground; everything outside it is solid;
## "shapes": the outlines of things standing inside it, each {"id", "points"}.

## Tall things Oliver can stand behind, cut out of the picture and drawn over him: {"name", "outline"} in picture pixels, and
## "sort" for a thing that is deep or stands at an angle: the back edge of where it stands on the ground. Whoever stands lower than that is
## beside it or in front of it, and is drawn over it. A number, or the points of that edge from left to right. Without it, the foot of the outline counts.
var TALL: Array[Dictionary] = []
## Things to look at: {"id", "pos" (the ground in front of it), "lines"}. A remark of Oliver's in the small caption, nothing more.
var LOOKS: Array[Dictionary] = []


func _ready() -> void:
	super()
	load("res://scripts/birds.gd").add_to(self, SCENE_ID) # the gulls of the beach and the viewpoint
	load("res://scripts/fishing.gd").add_to(self) # the fish of the lake and the beach, and catching them
	for look in LOOKS:
		interactables.append({"id": look.id, "pos": look.pos, "label": "Look", "lines": look.lines, "speaker": "Oliver"})


## Fishing (scripts/fishing.gd).
func _do_action(action: String) -> void:
	if action == "fish" and not scripted:
		get_node("Fishing").start(nearby.spot)


func _build_ground() -> void:
	super()
	for thing in TALL:
		var outline := PackedVector2Array(thing.outline)
		var box := Rect2(outline[0], Vector2.ZERO)
		for p in outline:
			box = box.expand(p)
		var sort = thing.get("sort", box.end.y)
		if sort is Array: # the back edge runs at an angle: each stretch of it is a piece of its own
			for i in sort.size() - 1:
				var left: float = box.position.x if i == 0 else sort[i].x
				var right: float = box.end.x if i == sort.size() - 2 else sort[i + 1].x
				var stretch := PackedVector2Array([Vector2(left, box.position.y), Vector2(right, box.position.y), Vector2(right, box.end.y), Vector2(left, box.end.y)])
				for piece in Geometry2D.intersect_polygons(outline, stretch):
					_add_cutout(thing.name, piece, maxf(sort[i].y, sort[i + 1].y))
		else:
			_add_cutout(thing.name, outline, sort)


## Sorted by its base line with the characters: it covers whoever stands higher up the picture than that.
func _add_cutout(id: String, outline: PackedVector2Array, base: float) -> void:
	var cutout := Polygon2D.new()
	cutout.name = id
	cutout.set_meta("thing", id) # several pieces of one thing cannot share a name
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
