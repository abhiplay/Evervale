extends SceneTree
## Makes the town map's road picture, assets/map/town_map_roads.png (white is road, black is everything else): the lanes, trails and the
## bridge are drawn from the hand-placed strokes below, traced over the painting. gen_road_graph.gd then turns the picture into the road graph.
## Run from the project folder after replacing the map picture or moving a stroke, then look at the overlay it saves:
##     Godot --headless --path . -s res://scripts/gen_road_mask.gd
## It prints where the overlay (the map with the roads tinted) was saved.

const MAP := "res://assets/map/town_map.webp"
const OUT := "res://assets/map/town_map_roads.png"
const OVERLAY := "user://road_mask_overlay.png"

## The roads: {name, width, points: [[x, y], ...]}, in map pixels.
const STROKES := [
	{"name": "home gate", "width": 18, "points": [[313, 799], [313, 828]]},
	{"name": "south road", "width": 22, "points": [[313, 828], [934, 828]]},
	{"name": "garden gate", "width": 18, "points": [[745, 828], [745, 797]]},
	{"name": "farm road", "width": 22, "points": [[934, 828], [934, 548]]},
	{"name": "farm path", "width": 20, "points": [[934, 727], [1078, 727], [1078, 714]]},
	{"name": "main road", "width": 22, "points": [[413, 548], [1256, 548]]},
	{"name": "lane of the cottages", "width": 20, "points": [[413, 548], [413, 398]]},
	{"name": "library road", "width": 22, "points": [[598, 548], [598, 324], [413, 324]]},
	{"name": "library steps", "width": 18, "points": [[526, 324], [526, 308]]},
	{"name": "forest road", "width": 20, "points": [[413, 324], [413, 185]]},
	{"name": "college road", "width": 22, "points": [[934, 548], [934, 257]]},
	{"name": "college path", "width": 20, "points": [[934, 339], [793, 339], [793, 322]]},
	{"name": "beach road", "width": 20, "points": [[934, 257], [1180, 257]]},
	{"name": "viewpoint road", "width": 20, "points": [[1077, 257], [1077, 107], [1356, 107]]},
	{"name": "stone bridge", "width": 20, "points": [[1256, 548], [1264, 533], [1278, 522], [1307, 516], [1326, 516], [1346, 524]]},
	{"name": "road from the bridge", "width": 20, "points": [[1326, 516], [1326, 405]]},
	{"name": "pier and lighthouse road", "width": 20, "points": [[1206, 405], [1438, 405], [1438, 390]]},
	{"name": "cabin trail, under the trees until the cabin is found", "width": 16, "points": [[295, 134], [307, 149], [326, 167], [357, 175], [393, 175], [413, 185]]},
]


var w := 0
var h := 0


func _initialize() -> void:
	var image := Image.load_from_file(MAP) if FileAccess.file_exists(MAP) else Image.load_from_file(ProjectSettings.globalize_path(MAP))
	w = image.get_width()
	h = image.get_height()
	var road := PackedByteArray()
	road.resize(w * h)
	for stroke in STROKES:
		_paint(road, stroke.points, stroke.width)
	var mask := Image.create(w, h, false, Image.FORMAT_L8)
	var overlay := Image.create(w, h, false, Image.FORMAT_RGB8)
	var count := 0
	for y in h:
		for x in w:
			var on := road[y * w + x] == 1
			mask.set_pixel(x, y, Color.WHITE if on else Color.BLACK)
			var base := image.get_pixel(x, y)
			overlay.set_pixel(x, y, base.lerp(Color(1, 0, 1), 0.55) if on else base)
			if on:
				count += 1
	mask.save_png(OUT)
	overlay.save_png(OVERLAY)
	print("wrote %s (%d road pixels of %d)" % [OUT, count, w * h])
	print("overlay: %s" % ProjectSettings.globalize_path(OVERLAY))
	quit()


func _paint(road: PackedByteArray, points: Array, width: float) -> void:
	for i in range(points.size() - 1):
		var a := Vector2(points[i][0], points[i][1])
		var b := Vector2(points[i + 1][0], points[i + 1][1])
		var steps := int(a.distance_to(b)) + 1
		for s in range(steps + 1):
			var p := a.lerp(b, float(s) / steps)
			var r := int(width / 2.0)
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if dx * dx + dy * dy <= r * r:
						var x := int(p.x) + dx
						var y := int(p.y) + dy
						if x >= 0 and y >= 0 and x < w and y < h:
							road[y * w + x] = 1
