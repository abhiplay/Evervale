class_name DogSprite
extends AnimatedSprite2D
## Charlie, the black Labrador (assets/characters/charlie, cut by tools/cut_pet.gd). His feet are at his position.
## rest(): lies on the floor, thumps his tail now and then and blinks. belly_rub(): rolls over, wriggles, then lies down again.
## walk(direction) and stand(direction): four directions; west is east turned round.
## sniff(to_the_left), dig(to_the_left), sit(to_the_left): seen from the side, with his nose to the ground, digging, or sitting up, pleased.

const FOLDER := "res://assets/characters/charlie/"
const CELL := Vector2(300, 260)
const FEET := 232.0
## How tall he stands in a cell, in cell pixels.
const STANDING := 170.0
## His standing height against Oliver's: the top of a Labrador's head reaches a man's hip.
const AGAINST_OLIVER := 0.46
## What he does lying down, as [picture, seconds]: rests, three thumps of the tail, blinks.
const REST := [[0, 2.4], [1, 0.1], [2, 0.14], [1, 0.1], [0, 0.16], [1, 0.1], [2, 0.14], [1, 0.1], [0, 0.16], [1, 0.1], [2, 0.14], [1, 0.1], [0, 1.8], [3, 0.35], [0, 1.2], [3, 0.3]]
const RUB := [[4, 0.35], [5, 0.3], [6, 0.3], [5, 0.3], [6, 0.3], [5, 0.3], [6, 0.3], [5, 0.3], [6, 0.3], [4, 0.45]]
## Nose to the ground, now and then a look ahead; and two paws going in turn.
const SNIFF := [[0, 0.35], [1, 0.22], [2, 0.3], [1, 0.22], [2, 0.3], [0, 0.4], [1, 0.22], [2, 0.22], [1, 0.3], [3, 0.9]]
const DIG := [[4, 0.11], [5, 0.11], [4, 0.11], [5, 0.11], [4, 0.11], [5, 0.11], [6, 0.34]]
const WALK_FPS := 9.0

## Oliver's height in the picture he is in, in picture pixels.
var oliver_height := 88.0


func _ready() -> void:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	_add(frames, "rest", "rest", REST, true)
	_add(frames, "rub", "rest", RUB, false)
	_add(frames, "sniff", "nose", SNIFF, true)
	_add(frames, "dig", "nose", DIG, true)
	_add(frames, "sit", "nose", [[7, 1.0]], true)
	var steps := range(8).map(func(i): return [i, 1.0 / WALK_FPS])
	for way in ["south", "east", "north"]:
		_add(frames, "walk_" + way, "walk_" + way, steps, true)
		_add(frames, "stand_" + way, "stand", [[{"south": 0, "east": 2, "north": 4}[way], 1.0]], true)
	sprite_frames = frames
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # drawn much smaller than his sheets
	centered = false
	offset = Vector2(-CELL.x / 2.0, -FEET)
	scale = Vector2.ONE * oliver_height * AGAINST_OLIVER / STANDING
	animation_finished.connect(rest)
	rest()


func rest() -> void:
	flip_h = false
	play("rest")


func belly_rub() -> void:
	flip_h = false
	play("rub")


func walk(direction: Vector2) -> void:
	_go("walk_", direction)


func stand(direction: Vector2) -> void:
	_go("stand_", direction)


func sniff(to_the_left := false) -> void:
	flip_h = to_the_left
	play("sniff")


func dig(to_the_left := false) -> void:
	flip_h = to_the_left
	play("dig")


func sit(to_the_left := false) -> void:
	flip_h = to_the_left
	play("sit")


func _go(what: String, direction: Vector2) -> void:
	var across := absf(direction.x) >= absf(direction.y)
	flip_h = across and direction.x < 0.0
	play(what + ("east" if across else "south" if direction.y > 0.0 else "north"))


func _add(frames: SpriteFrames, animation_name: String, strip: String, steps: Array, looped: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, 1.0)
	frames.set_animation_loop(animation_name, looped)
	var sheet: Texture2D = load(FOLDER + strip + ".png")
	for step in steps:
		var part := AtlasTexture.new()
		part.atlas = sheet
		part.region = Rect2(Vector2(step[0] * CELL.x, 0), CELL)
		frames.add_frame(animation_name, part, step[1])
