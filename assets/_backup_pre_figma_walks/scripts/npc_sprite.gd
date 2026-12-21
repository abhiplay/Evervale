class_name NpcSprite
extends AnimatedSprite2D
## A townsperson from the licensed sheets (assets/characters/npcs, made by scripts/build_npc_sheets.py): an idle loop and a
## walk cycle in each of four directions. Every frame is FRAME_W x FRAME_H with the feet on the bottom edge, so the figure
## keeps its place when the animation changes.

const FRAME_W := 97
const FRAME_H := 91
const IDLE_COLUMNS := 28
const WALK_COLUMNS := 7
const IDLE_FPS := 6.0
const WALK_FPS := 8.0
## The row of each walk direction in the walk sheet.
const WALK_ROWS := {"down": 0, "left": 1, "right": 2, "up": 3}

## The sheets' path without the _idle.png / _walk.png ending, e.g. res://assets/characters/npcs/henry.
var sheet_base := ""
var figure_scale := 1.2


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
			_add_animation(frames, "walk_" + direction, walk, WALK_COLUMNS, WALK_ROWS[direction], WALK_FPS)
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


## Plays the walk for the way she is moving: whichever axis dir leans more on.
func walk(dir: Vector2) -> void:
	var direction := "down"
	if absf(dir.x) > absf(dir.y):
		direction = "right" if dir.x > 0.0 else "left"
	else:
		direction = "down" if dir.y > 0.0 else "up"
	var anim := "walk_" + direction
	if not sprite_frames.has_animation(anim):
		return
	if animation != anim or not is_playing():
		play(anim)


func stand() -> void:
	if animation != "idle" or not is_playing():
		play("idle")
