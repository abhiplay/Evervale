class_name Angler
extends Node2D
## A seated figure fishing with his back to us (Walter Brooks, at the lake's cove): eight painted frames, with the line and the float
## drawn here, so the line always runs from the rod's tip. The node stands where his seat meets the bench.

const SHEET := "res://assets/characters/walter/fishing.png"
const DATA := "res://data/walter_fishing.json"
## His middle in a frame, in frame pixels.
const SEAT_X := 64.0
## His size in a scene is its PLAYER_SCALE times this.
const FIGURE_SCALE := 2.86
## What he does, as [frame, seconds]: he breathes a few times, looks down at the float, lifts the rod to try the line, and settles.
const LOOP := [
	[0, 1.1], [1, 0.8], [2, 0.8], [0, 1.1], [1, 0.8], [2, 0.8], [0, 1.1], [1, 0.8], [2, 0.8],
	[3, 1.6], [4, 0.28], [5, 0.9], [6, 0.35], [7, 0.6],
]

## Where the float lies on the water, from the seat.
var float_at := Vector2(62, -118)
var figure_scale := 0.4
var sprite: AnimatedSprite2D
var _tips := []
var _sole := 0.0
var _tip := Vector2.ZERO
var _time := 0.0


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var sheet: Texture2D = load(SHEET)
	var size := Vector2(data.frame_width, data.frame_height)
	_sole = data.soles[0]
	for tip in data.tips:
		_tips.append((Vector2(tip[0], tip[1]) - Vector2(SEAT_X, _sole)) * figure_scale)
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	frames.add_animation("fishing")
	frames.set_animation_speed("fishing", 1.0)
	for step in LOOP:
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(Vector2(step[0] * size.x, 0), size)
		frames.add_frame("fishing", atlas, step[1])
	sprite = AnimatedSprite2D.new()
	sprite.name = "Figure"
	sprite.sprite_frames = frames
	sprite.centered = false
	sprite.offset = -Vector2(SEAT_X, _sole)
	sprite.scale = Vector2.ONE * figure_scale
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sprite)
	sprite.play("fishing")
	_tip = rod_tip()


## The rod's tip in the frame showing now, from the seat.
func rod_tip() -> Vector2:
	return _tips[LOOP[sprite.frame][0]]


func _process(delta: float) -> void:
	_time += delta
	_tip = _tip.lerp(rod_tip(), minf(1.0, delta * 14.0))
	queue_redraw()


func _draw() -> void:
	# The float bobs on the swell, and is drawn along a little while he lifts the rod.
	var lift := clampf((_tips[0].y - _tip.y) / 8.0, 0.0, 1.0)
	var at := float_at + Vector2(-3.0 * lift, sin(_time * 1.7) * 1.2 - 1.5 * lift)
	for ring in 2:
		var age := fmod(_time * 0.35 + ring * 0.5, 1.0)
		draw_set_transform(float_at, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 3.0 + age * 10.0, 0.0, TAU, 24, Color(0.8, 0.9, 0.9, 0.3 * (1.0 - age)), 1.0, true)
	draw_set_transform(Vector2.ZERO)
	var line := PackedVector2Array()
	var slack := 14.0 * (1.0 - lift)
	for i in 13:
		var t := i / 12.0
		line.append(_tip.lerp(at, t) + Vector2(0, slack * 4.0 * t * (1.0 - t) * 0.5))
	draw_polyline(line, Color(0.93, 0.93, 0.86, 0.6), 0.8, true)
	draw_circle(at, 2.4, Color("#f3ead6"))
	draw_circle(at + Vector2(0, -1.6), 1.9, Color("#c8452f"))
