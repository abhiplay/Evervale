extends SceneTree
## Makes the solid areas of a scene picture (data/<name>_collision.json) from its walkable outline: "walk" is the outline of the ground
## Oliver can stand on, in picture pixels, and "blocks" are the ellipses [x, y, half width, half height] and outlines inside it that he
## cannot. Everything else becomes rows of solid boxes, which scripts/exterior_home.gd reads. Change the outline, then run:
## godot --headless --path . -s res://tools/walk_outline.gd -- forest cave_entrance

const SIZE := Vector2i(1672, 941)
const STEP := 4


func _initialize() -> void:
	for id in OS.get_cmdline_user_args():
		var path := "res://data/%s_collision.json" % id
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		var walk := _points(data.walk)
		var holes: Array[PackedVector2Array] = []
		for block in data.blocks:
			holes.append(_points(block) if block[0] is Array else _ellipse(block))
		var solids := []
		var above := {} # the last row's boxes, by their left and right ends, so that equal rows join into one box
		for y in range(0, SIZE.y, STEP):
			var row := {}
			var from := -1
			for x in range(0, SIZE.x + STEP, STEP):
				var solid := x < SIZE.x and _solid(Vector2(x + 2, y + 2), walk, holes)
				if solid and from < 0:
					from = x
				elif not solid and from >= 0:
					var ends := Vector2i(from, x)
					if above.has(ends):
						row[ends] = above[ends]
						row[ends].rect[3] += STEP
					else:
						row[ends] = {"rect": [from, y, x - from, STEP]}
						solids.append(row[ends])
					from = -1
			above = row
		for i in solids.size():
			solids[i] = {"id": "solid_%d" % i, "rect": solids[i].rect}
		data.solids = solids
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(data, "", false) + "\n")
		print(id, " ", solids.size(), " boxes")
	quit()


func _solid(at: Vector2, walk: PackedVector2Array, holes: Array[PackedVector2Array]) -> bool:
	if not Geometry2D.is_point_in_polygon(at, walk):
		return true
	return holes.any(func(hole): return Geometry2D.is_point_in_polygon(at, hole))


func _points(list: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for p in list:
		points.append(Vector2(p[0], p[1]))
	return points


func _ellipse(e: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 24:
		points.append(Vector2(e[0], e[1]) + Vector2(e[2], e[3]) * Vector2.from_angle(TAU * i / 24))
	return points
