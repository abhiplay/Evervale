extends Node2D
## Shows where the player clicked on the town map. A click that sends Oliver off leaves a gold ring on the road where he will stop; it stays until
## he is there. A click he cannot walk to (off the roads, or on a road that is still closed) shows a small red cross for a moment.
## No class_name: loaded by path in world_map.gd.

const GOLD := Color("#ffd24a")
const RED := Color("#f0604a")
const DARK := Color(0.14, 0.05, 0.02, 0.95)
const RING := 18.0
## A ring runs outwards from the click, and the cross fades, in this many seconds.
const BURST := 0.5
const CROSS_SECONDS := 0.8

## Where he is going, and the last click he could not walk to; Vector2.INF when there is none.
var goal := Vector2.INF
var refused := Vector2.INF
var _goal_time := 0.0
var _refused_time := 0.0


func _init() -> void:
	name = "ClickMark"
	z_index = 8 # over the fog and the birds


func show_walk(point: Vector2) -> void:
	goal = point
	refused = Vector2.INF
	_goal_time = 0.0
	queue_redraw()


## If he is on his way somewhere he goes on, and so does the ring.
func show_no(point: Vector2) -> void:
	refused = point
	_refused_time = 0.0
	queue_redraw()


## He has arrived, or the walk has ended.
func clear() -> void:
	goal = Vector2.INF
	queue_redraw()


func _process(delta: float) -> void:
	if goal == Vector2.INF and refused == Vector2.INF:
		return
	_goal_time += delta
	_refused_time += delta
	if _refused_time > CROSS_SECONDS:
		refused = Vector2.INF
	queue_redraw()


func _draw() -> void:
	if goal != Vector2.INF:
		if _goal_time < BURST:
			var k := _goal_time / BURST
			draw_arc(goal, lerpf(10.0, 56.0, k), 0.0, TAU, 48, Color(GOLD, 1.0 - k), 6.0, true)
		var ring := RING + 3.0 * sin(_goal_time * 5.0)
		draw_circle(goal, ring, Color(DARK, 0.45))
		draw_arc(goal, ring, 0.0, TAU, 40, DARK, 10.0, true)
		draw_arc(goal, ring, 0.0, TAU, 40, GOLD, 5.0, true)
		draw_circle(goal, 6.0, GOLD)
	if refused != Vector2.INF:
		var left := clampf((CROSS_SECONDS - _refused_time) / 0.35, 0.0, 1.0)
		for look in [[DARK, 10.0], [RED, 5.0]]:
			for way in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(refused - way * 11.0, refused + way * 11.0, Color(look[0], look[0].a * left), look[1], true)
