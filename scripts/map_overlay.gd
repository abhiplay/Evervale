class_name MapOverlay
extends Node2D
## Drawn over the town map picture: every place's name in big lettering over its building, a padlock on a locked place, and a green "!" over every
## place the current objective points to. The gates themselves are not drawn (F3 shows them). Nothing here is clickable: Oliver walks the roads, and enters a place at its gate.

const GOLD := Color("#f2d675")
const GREEN := Color("#7fe36a")
const OUTLINE := Color(0.02, 0.02, 0.03, 1.0)
const LABEL := Color("#f6edd2")
## The names are big and bold with a thick dark outline, as on the reference map, so they read over any painting.
const LABEL_SIZE := 24
const LABEL_OUTLINE := 8

var map: Node2D
var _time := 0.0


func _init(host: Node2D) -> void:
	map = host
	name = "MapOverlay"
	z_index = 8


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if map.debug_draw:
		_debug()
	for zone in map.zones:
		var locked: bool = not map.is_unlocked(zone.id)
		_name(map.label_point(zone), zone.name)
		if locked:
			_padlock(map.label_point(zone) + Vector2(0, -26))
	# The place the objective points to is shown by the destination pin (destination_marker.gd), one marker per place; the
	# "!" that used to be drawn here is not drawn any more. map.marked still names those places (for tests and the pin).


## The debug view (F3): road edges (green open, red locked), road nodes with their ids, each place's trigger radius, the
## road point a click chose, and the route being walked.
func _debug() -> void:
	var graph: RoadGraph = map.road_graph
	var font := ThemeDB.fallback_font
	for i in graph.edges.size():
		var colour := Color(0.3, 1.0, 0.4, 0.9) if graph.edge_open(i) else Color(1.0, 0.25, 0.25, 0.95)
		draw_polyline(graph.edges[i].pts, colour, 3.0)
	for id in graph.node_ids:
		var colour := Color.WHITE if graph.node_open(id) else Color(1.0, 0.25, 0.25)
		draw_circle(graph.node_pos[id], 5.0, colour)
		draw_string(font, graph.node_pos[id] + Vector2(6, -6), id, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.9))
	for zone in map.zones:
		var centre: Vector2 = map._zone_centre(zone)
		draw_arc(centre, zone.radius, 0, TAU, 32, Color(0.4, 0.7, 1.0, 0.9), 2.0)
	if map.is_walking():
		var rest := PackedVector2Array([map.player.position])
		for i in range(map.route_index, map.route_points.size()):
			rest.append(map.route_points[i])
		if rest.size() >= 2:
			draw_polyline(rest, Color(1.0, 0.9, 0.2, 0.95), 4.0)
	if map.has_target:
		var t: Vector2 = map.target_point
		draw_line(t + Vector2(-9, -9), t + Vector2(9, 9), Color(1.0, 0.3, 0.9), 3.0)
		draw_line(t + Vector2(-9, 9), t + Vector2(9, -9), Color(1.0, 0.3, 0.9), 3.0)


## A green disc with a white "!".
func _bang(at: Vector2) -> void:
	draw_circle(at, 17.0, Color(GREEN, 0.3))
	draw_circle(at, 12.0, OUTLINE)
	draw_circle(at, 10.5, GREEN)
	draw_rect(Rect2(at + Vector2(-1.8, -7.0), Vector2(3.6, 9.0)), Color.WHITE)
	draw_circle(at + Vector2(0, 5.2), 2.1, Color.WHITE)


func _padlock(at: Vector2) -> void:
	draw_arc(at + Vector2(0, -4), 5.0, PI, TAU, 12, LABEL, 2.5)
	draw_rect(Rect2(at + Vector2(-7, -4), Vector2(14, 11)), OUTLINE)
	draw_rect(Rect2(at + Vector2(-6, -3), Vector2(12, 9)), LABEL)


## A name centred on the point: bold serif lettering with a thick dark outline and no plate behind it.
func _name(at: Vector2, text: String) -> void:
	var font := UiKit.bold_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, LABEL_SIZE).x
	var baseline := Vector2(at.x - width / 2.0, at.y + LABEL_SIZE * 0.35)
	draw_string_outline(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, LABEL_OUTLINE, OUTLINE)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, LABEL_SIZE, LABEL)
