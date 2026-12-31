extends SceneTree
## Makes the town map's two pictures from the paintings in docs/art_requests/map: assets/map/town_map.webp (the map, where the forest shows
## nothing but trees and the trail going in) and assets/map/cabin_found.png (the Hale Cabin's clearing with its trail, soft at the edges, which
## world_map.gd lays over the forest once Oliver has found the cabin).
##     Godot --headless --path . -s res://tools/make_town_map.gd

const MAP_W := 1670
const MAP_H := 941
## The clearing, in pixels of that first painting: its outline, and the corner and size of the piece cut out.
const CLEARING := [[128, 100], [160, 70], [215, 72], [250, 105], [268, 150], [312, 168], [345, 186], [372, 206], [376, 232], [350, 238], [330, 222], [285, 212], [240, 208], [190, 214], [140, 204], [124, 160]]
const PIECE := Rect2i(100, 50, 300, 210)
const FEATHER := 14.0
## The painting the clearing is cut from is a little larger than the map (which has ground added round the village): the piece is made to fit.
const PIECE_SIZE := Vector2i(271, 190)

## The painting has small lanes among the cottages that lead nowhere: [place, from where on the painting, soft edge in pixels, turned on its side].
## Grass from the garden's lawn goes over them; then the fence and the kerbs are closed with copies of the pieces next to them.
const COVERS := [
	[Rect2i(333, 470, 34, 96), Vector2i(707, 650), 5.0, false],
	[Rect2i(345, 531, 58, 34), Vector2i(707, 690), 5.0, true],
	[Rect2i(349, 370, 21, 36), Vector2i(712, 655), 3.0, false],
	[Rect2i(352, 383, 50, 28), Vector2i(709, 700), 3.0, true],
	[Rect2i(457, 500, 24, 42), Vector2i(483, 500), 2.0, false],
	[Rect2i(402, 382, 5, 30), Vector2i(402, 426), 1.0, false],
	[Rect2i(402, 530, 5, 29), Vector2i(402, 480), 1.0, false],
]
## The roof the grass runs into, put back from the painting before this one (map_wide.png).
const ROOF := [[343, 405], [371, 392.5], [379, 403], [391, 423], [343, 423]]


func _initialize() -> void:
	var map := Image.load_from_file("res://docs/art_requests/map/map_grid.png")
	map.convert(Image.FORMAT_RGB8)
	map.crop(MAP_W, MAP_H)
	_close_cottage_lanes(map)
	map.save_webp("res://assets/map/town_map.webp", true, 0.95)
	var found := Image.load_from_file("res://docs/art_requests/map/map_a.png")
	found.convert(Image.FORMAT_RGBA8)
	var piece := found.get_region(PIECE)
	var outline := PackedVector2Array()
	for p in CLEARING:
		outline.append(Vector2(p[0], p[1]) - Vector2(PIECE.position))
	for y in PIECE.size.y:
		for x in PIECE.size.x:
			var at := Vector2(x, y)
			var edge := INF
			for i in outline.size():
				edge = minf(edge, at.distance_to(Geometry2D.get_closest_point_to_segment(at, outline[i], outline[(i + 1) % outline.size()])))
			var inside := Geometry2D.is_point_in_polygon(at, outline)
			var c := piece.get_pixel(x, y)
			c.a = smoothstep(0.0, FEATHER, edge) if inside else 0.0
			piece.set_pixel(x, y, c)
	piece.resize(PIECE_SIZE.x, PIECE_SIZE.y, Image.INTERPOLATE_LANCZOS)
	piece.save_png("res://assets/map/cabin_found.png")
	quit()


func _close_cottage_lanes(map: Image) -> void:
	var painted: Image = map.duplicate()
	for cover in COVERS:
		var place: Rect2i = cover[0]
		for y in place.size.y:
			for x in place.size.x:
				var edge := minf(minf(x, place.size.x - 1 - x), minf(y, place.size.y - 1 - y)) + 1.0
				var from: Vector2i = cover[1] + (Vector2i(y, x) if cover[3] else Vector2i(x, y))
				var at := place.position + Vector2i(x, y)
				map.set_pixelv(at, map.get_pixelv(at).lerp(painted.get_pixelv(from), clampf(edge / cover[2], 0.0, 1.0)))
	var before := Image.load_from_file("res://docs/art_requests/map/map_wide.png")
	before.convert(Image.FORMAT_RGB8)
	var roof := PackedVector2Array()
	for p in ROOF:
		roof.append(Vector2(p[0], p[1]))
	for y in range(390, 424):
		for x in range(343, 392):
			if Geometry2D.is_point_in_polygon(Vector2(x, y), roof):
				map.set_pixel(x, y, before.get_pixel(x, y))
