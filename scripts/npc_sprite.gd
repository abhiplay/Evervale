class_name NpcSprite
extends AnimatedSprite2D
## A townsperson from the licensed sheets (assets/characters/npcs, made by scripts/build_npc_sheets.py): an idle loop and a
## walk cycle in each of four directions. Every frame is FRAME_W x FRAME_H with the feet on the bottom edge, so the figure
## keeps its place when the animation changes.

const FRAME_W := 97
const FRAME_H := 91
const IDLE_COLUMNS := 28
## The walk sheet holds 7 columns for the older townsfolk sheets and 8 for the Figma ones; the real count is read from its width.
const WALK_COLUMNS := 7
const IDLE_FPS := 6.0
const WALK_FPS := 8.0
## The row of each walk direction in the walk sheet.
const WALK_ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}

## The sheets' path without the _idle.png / _walk.png ending, e.g. res://assets/characters/npcs/henry.
var sheet_base := ""
var figure_scale := 1.2
## The way she last walked or faced (down, left, right, up), or "" before she has.
var _facing := ""


func _ready() -> void:
	var idle: Texture2D = load(sheet_base + "_idle.png")
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	# The idle strip is as long as it is: IDLE_COLUMNS frames for the townsfolk, more or fewer for a character drawn from
	# her own art (Elder Ashby, Rose). A character with no _walk.png is a standing figure: she has no walk animations.
	_add_animation(frames, "idle", idle, int(idle.get_width() / FRAME_W), 0, IDLE_FPS)
	if ResourceLoader.exists(sheet_base + "_walk.png"):
		var walk: Texture2D = load(sheet_base + "_walk.png")
		for direction in WALK_ROWS:
			_add_animation(frames, "walk_" + direction, walk, maxi(1, int(walk.get_width() / FRAME_W)), WALK_ROWS[direction], WALK_FPS)
	sprite_frames = frames
	centered = false
	offset = Vector2(-FRAME_W / 2.0, -FRAME_H)
	scale = Vector2.ONE * figure_scale
	play("idle")


func _add_animation(frames: SpriteFrames, anim: String, texture: Texture2D, columns: int, row: int, fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for column in columns:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(column * FRAME_W, row * FRAME_H, FRAME_W, FRAME_H)
		frames.add_frame(anim, atlas)


## Plays the walk for the way she is moving: whichever axis dir leans more on. The direction already being walked is kept
## until the other axis leans clearly more, so a slanting path does not flicker between two rows.
func walk(dir: Vector2) -> void:
	var direction := _direction_of(dir)
	var anim := "walk_" + direction
	if not sprite_frames.has_animation(anim):
		return
	_facing = direction
	if animation != anim or not is_playing():
		play(anim)


func _direction_of(dir: Vector2) -> String:
	var horizontal := absf(dir.x) > absf(dir.y)
	if _facing != "" and absf(absf(dir.x) - absf(dir.y)) < 0.15 * dir.length():
		horizontal = _facing in ["left", "right"]
	if horizontal:
		return "right" if dir.x > 0.0 else "left"
	return "down" if dir.y > 0.0 else "up"


## Stands still. After a walk she keeps facing the way she was going (the first, standing frame of that walk); one who has
## not walked yet plays her idle.
func stand() -> void:
	if _facing != "" and sprite_frames.has_animation("walk_" + _facing):
		_hold_frame("walk_" + _facing)
	elif animation != "idle" or not is_playing():
		play("idle")


## Turns to face a point's direction and stands still (while someone talks to her). A figure with no walk art does nothing.
func face(dir: Vector2) -> void:
	if dir.length() < 0.1:
		return
	var direction := _direction_of(dir)
	if not sprite_frames.has_animation("walk_" + direction):
		return
	_facing = direction
	_hold_frame("walk_" + direction)


func _hold_frame(anim: String) -> void:
	if animation != anim:
		animation = anim
	if is_playing() or frame != 0:
		stop()
		frame = 0
