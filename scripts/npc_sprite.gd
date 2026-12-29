class_name NpcSprite
extends AnimatedSprite2D
## A townsperson (assets/characters/npcs): a walk cycle and a standing pose in each of four directions, cut by
## tools/cut_walk_rows.gd. All cells of a figure have the size of one row of its _stand.png, with the feet on one line, so the
## figure keeps its place when the animation changes. An older sheet with no _stand.png (made by scripts/build_npc_sheets.py)
## still works: an idle loop and walks of FRAME_W x FRAME_H, the feet on the bottom edge.

const FRAME_W := 97
const FRAME_H := 91
## Where the feet are in a cell cut by tools/cut_walk_rows.gd (the front foot of a stride reaches below them), and how tall the figure is.
const FEET_FROM_BOTTOM := 30
const FIGURE_HEIGHT := 246.0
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
## How tall to draw the figure, in the scene's pixels: when set, figure_scale is worked out from the art. The sheets differ a little.
var figure_height := 0.0
## The way she last walked or faced (down, left, right, up), or "" before she has.
var _facing := ""
var _cell := Vector2i(FRAME_W, FRAME_H)


func _ready() -> void:
	var idle: Texture2D = load(sheet_base + "_idle.png")
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	var poses: Texture2D = load(sheet_base + "_stand.png") if ResourceLoader.exists(sheet_base + "_stand.png") else null
	if poses != null:
		_cell = Vector2i(poses.get_width(), int(poses.get_height() / WALK_ROWS.size()))
		for direction in WALK_ROWS:
			_add_animation(frames, "stand_" + direction, poses, 1, WALK_ROWS[direction], IDLE_FPS)
	# The idle strip is as long as it is: IDLE_COLUMNS frames for the townsfolk, more or fewer for a character drawn from
	# her own art (Elder Ashby, Rose). A character with no _walk.png is a standing figure: she has no walk animations.
	_add_animation(frames, "idle", idle, int(idle.get_width() / _cell.x), 0, IDLE_FPS)
	if ResourceLoader.exists(sheet_base + "_walk.png"):
		var walk: Texture2D = load(sheet_base + "_walk.png")
		for direction in WALK_ROWS:
			_add_animation(frames, "walk_" + direction, walk, maxi(1, int(walk.get_width() / _cell.x)), WALK_ROWS[direction], WALK_FPS)
	sprite_frames = frames
	centered = false
	offset = Vector2(-_cell.x / 2.0, -_cell.y + (FEET_FROM_BOTTOM if poses != null else 0))
	if poses != null and figure_height > 0.0:
		figure_scale = figure_height / FIGURE_HEIGHT
	elif figure_height > 0.0:
		var image := idle.get_image()
		if image.is_compressed():
			image.decompress()
		figure_scale = figure_height / image.get_region(Rect2i(0, 0, FRAME_W, FRAME_H)).get_used_rect().size.y
	scale = Vector2.ONE * figure_scale
	play("idle")


func _add_animation(frames: SpriteFrames, anim: String, texture: Texture2D, columns: int, row: int, fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for column in columns:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(column * _cell.x, row * _cell.y, _cell.x, _cell.y)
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


## Stands still. After a walk she keeps facing the way she was going (in the standing pose of that direction); one who has
## not walked yet plays her idle.
func stand() -> void:
	if _facing != "" and sprite_frames.has_animation(_standing(_facing)):
		_hold_frame(_standing(_facing))
	elif animation != "idle" or not is_playing():
		play("idle")


## Turns to face a point's direction and stands still (while someone talks to her). A figure with no art for that does nothing.
func face(dir: Vector2) -> void:
	if dir.length() < 0.1:
		return
	var direction := _direction_of(dir)
	if not sprite_frames.has_animation(_standing(direction)):
		return
	_facing = direction
	_hold_frame(_standing(direction))


## The animation whose first frame is the standing pose for a direction: its own pose, or the walk's first frame in an older sheet.
func _standing(direction: String) -> String:
	return ("stand_" if sprite_frames.has_animation("stand_" + direction) else "walk_") + direction


func _hold_frame(anim: String) -> void:
	if animation != anim:
		animation = anim
	if is_playing() or frame != 0:
		stop()
		frame = 0
