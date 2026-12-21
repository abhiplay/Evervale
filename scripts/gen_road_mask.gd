extends SceneTree
## Makes the town map's road picture, assets/map/town_map_roads.png (white is road, black is everything else), from the map
## itself: the grey asphalt is found by its colour, specks and stray grey are dropped, and the stretches that are not asphalt
## (dirt trails, the stone bridge) are added from the hand-placed strokes below. gen_road_graph.gd then turns the picture into
## the road graph. Run from the project folder after replacing the map picture, then look at the overlay it saves:
##     Godot --headless --path . -s res://scripts/gen_road_mask.gd
## It prints where the overlay (the map with the roads tinted) was saved.

const MAP := "res://assets/map/town_map.webp"
const OUT := "res://assets/map/town_map_roads.png"
const OVERLAY := "user://road_mask_overlay.png"

## Asphalt: grey (low saturation), mid-dark.
const MAX_SATURATION := 0.28
const MIN_VALUE := 0.22
const MAX_VALUE := 0.52
## Regions smaller than this many pixels are not roads.
const MIN_REGION := 5000
## Gaps this wide (the painted pedestrian crossings are the widest) are closed: the closing kernel's radius.
const GAP_CLOSING := 16
## Hand-placed strokes: {points: [[x, y], ...], width}, in map pixels. Dirt trails and bridges are not asphalt.
const STROKES := [
	{"name": "forest trail", "width": 14, "points": [[165, 432], [165, 410], [178, 396], [200, 380], [212, 345], [218, 310], [250, 276], [290, 242], [276, 220], [298, 198], [322, 186]]},
	{"name": "road to the stone bridge", "width": 20, "points": [[1150, 563], [1245, 568], [1295, 582], [1345, 592], [1395, 596], [1412, 590]]},
	{"name": "stone bridge", "width": 18, "points": [[1412, 590], [1440, 570], [1505, 548], [1560, 556], [1592, 582]]},
	{"name": "east road down to the bridge", "width": 22, "points": [[1592, 582], [1586, 540], [1580, 500]]},
	{"name": "north road to the lighthouse headland", "width": 20, "points": [[1170, 310], [1250, 310], [1330, 311], [1400, 309]]},
	{"name": "bottom road, east end", "width": 20, "points": [[1070, 894], [1190, 894], [1250, 893], [1300, 898]]},
]
## Rectangles to add (road the colour test missed: crossings, bridge decks) and to remove (grey that is not road).
const ADD := []
const REMOVE := []

var w := 0
var h := 0


func _initialize() -> void:
	var image := Image.load_from_file(MAP) if FileAccess.file_exists(MAP) else Image.load_from_file(ProjectSettings.globalize_path(MAP))
	w = image.get_width()
	h = image.get_height()
	var road := PackedByteArray()
	road.resize(w * h)
	for y in h:
		for x in w:
			var c := image.get_pixel(x, y)
			var s := c.s
			var v := c.v
			if s <= MAX_SATURATION and v >= MIN_VALUE and v <= MAX_VALUE and c.r >= c.b - 0.03:
				road[y * w + x] = 1
	road = _open(road, 2)
	road = _close(road, 4)
	for rect in ADD:
		_fill(road, Rect2i(rect[0], rect[1], rect[2], rect[3]), 1)
	for rect in REMOVE:
		_fill(road, Rect2i(rect[0], rect[1], rect[2], rect[3]), 0)
	road = _drop_small(road)
	for stroke in STROKES:
		_paint(road, stroke.points, stroke.width)
	# Crossings and gaps in the paint: a closing as wide as the widest one joins the road across them.
	road = _close(road, GAP_CLOSING)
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


func _fill(road: PackedByteArray, rect: Rect2i, value: int) -> void:
	for y in range(maxi(rect.position.y, 0), mini(rect.end.y, h)):
		for x in range(maxi(rect.position.x, 0), mini(rect.end.x, w)):
			road[y * w + x] = value


## Keeps the regions of road at least MIN_REGION pixels big.
func _drop_small(road: PackedByteArray) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(w * h)
	var out := PackedByteArray()
	out.resize(w * h)
	for start in w * h:
		if road[start] == 0 or seen[start] == 1:
			continue
		var region: Array = []
		var queue: Array = [start]
		seen[start] = 1
		while not queue.is_empty():
			var cur: int = queue.pop_back()
			region.append(cur)
			var x := cur % w
			var y := cur / w
			for n in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
				var nx: int = x + n[0]
				var ny: int = y + n[1]
				if nx >= 0 and ny >= 0 and nx < w and ny < h:
					var idx: int = ny * w + nx
					if road[idx] == 1 and seen[idx] == 0:
						seen[idx] = 1
						queue.append(idx)
		if region.size() >= MIN_REGION:
			for idx in region:
				out[idx] = 1
	return out


func _close(src: PackedByteArray, r: int) -> PackedByteArray:
	return _erode(_dilate(src, r), r)


func _open(src: PackedByteArray, r: int) -> PackedByteArray:
	return _dilate(_erode(src, r), r)


func _dilate(src: PackedByteArray, r: int) -> PackedByteArray:
	return _pass(_pass(src, r, true, true), r, false, true)


func _erode(src: PackedByteArray, r: int) -> PackedByteArray:
	return _pass(_pass(src, r, true, false), r, false, false)


## One separable pass of a box filter: a pixel becomes 1 if any (dilate) or all (erode) pixels within r along the row or
## column are 1, counted with running sums.
func _pass(src: PackedByteArray, r: int, horizontal: bool, any: bool) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	var length := w if horizontal else h
	var lines := h if horizontal else w
	var sums := PackedInt32Array()
	sums.resize(length + 1)
	for line in lines:
		for i in length:
			var idx := line * w + i if horizontal else i * w + line
			sums[i + 1] = sums[i] + src[idx]
		for i in length:
			var lo := maxi(i - r, 0)
			var hi := mini(i + r, length - 1)
			var count := sums[hi + 1] - sums[lo]
			var value := 1 if (count > 0 if any else count == 2 * r + 1) else 0
			var idx := line * w + i if horizontal else i * w + line
			out[idx] = value
	return out
