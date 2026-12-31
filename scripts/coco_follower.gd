extends Node
## Coco, the orange tabby kitten, follows Oliver while A Garden of Our Own (EV-MQ-002) is on: from the flag garden_quest_given
## until the mission is completed. A child of the Forest, the Community Garden and the cottage front garden (no class_name; load
## it by path). She has no collision, so she can never block Oliver, a door or a gate.
##
## She never steers through the scene: she walks along Oliver's own recent trail (the positions he has walked), a little behind
## him (LAG pixels of path), so she stays on ground he could stand on. She is a figure in the depth-sorted group (add_figure).
## Drawn like Charlie (tools/cut_cat.gd). Walk frames: assets/characters/coco_walk/coco_walk_<south|east|north|west>_<0..3>.png, four steps, 8 a second while moving,
## her standing pose when still. The mud event can make her stop and sniff (sniff()) for a few seconds; it works without her.

const FRAMES_PATH := "res://assets/characters/coco_walk/coco_walk_%s_%d.png"
## Standing pose per direction (her own art, not a walk frame); falls back to walk frame 0 if a file is missing.
const IDLE_PATH := "res://assets/characters/coco_walk/coco_idle_%s.png"
const DIRS := ["south", "east", "north", "west"]
const STEPS := 4
const FPS := 8.0
const LAG := 52.0
const MAX_SPEED := 250.0
const CATCH_UP := 7.0
## Scale of the 256 px canvas, and where the cat's body sits above her foot point (canvas pixels, before the scale).
const SPRITE_SCALE := 0.26
const SPRITE_OFFSET := Vector2(0, -80)
## A jump of Oliver bigger than this in one frame (a teleport) restarts the trail there.
const JUMP := 160.0
const STEP := 3.0

var _host: Node2D
var _sprite: Sprite2D
var _textures := {}
var _trail: PackedVector2Array = PackedVector2Array()
## Coco's place along the trail, as a length from the start of the trail.
var _s := 0.0
var _trail_start := 0.0
var _total := 0.0
var _facing := "south"
var _anim := 0.0
var _check := 0.0
var _enabled := false
var _sniff_left := 0.0
var moving := false


## True while the garden quest is on: given by Amelia and not completed yet.
static func quest_on() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return world.get("garden_quest_given", false) == true and not SaveSystem.state.completed_missions.has("EV-MQ-002")


func _init(host: Node2D = null) -> void:
	_host = host
	name = "CocoFollower"


func _ready() -> void:
	set_physics_process(false)
	if _host == null:
		_host = get_parent() as Node2D
	if _host == null or not quest_on() or _host.get("player") == null:
		return
	for dir in DIRS:
		for i in STEPS:
			var texture = load(FRAMES_PATH % [dir, i])
			if texture == null:
				return # the art cannot load: no follower, nothing else changes
			_textures[dir + str(i)] = texture
		var idle = load(IDLE_PATH % dir)
		if idle != null:
			_textures[dir + "idle"] = idle
	_sprite = Sprite2D.new()
	_sprite.name = "Coco"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_sprite.texture = _textures["south0"]
	_sprite.scale = Vector2.ONE * SPRITE_SCALE * (_host.PLAYER_SCALE / 0.16)
	_sprite.offset = SPRITE_OFFSET
	_host.add_figure(_sprite)
	# She starts a step beside and behind Oliver, inside the picture.
	var start: Vector2 = _host.player.position + Vector2(-30, 10)
	var bounds: Vector2 = _host.get("IMAGE_SIZE") if _host.get("IMAGE_SIZE") != null else Vector2(1672, 941)
	start = start.clamp(Vector2(4, 4), bounds - Vector2(4, 4))
	_reset_trail(start, _host.player.position)
	_sprite.position = start  # drawn beside Oliver from the first frame, not at the corner until the first step
	_enabled = true
	_apply()
	set_physics_process(true)


func _exit_tree() -> void:
	_enabled = false
	if _sprite != null and is_instance_valid(_sprite) and _sprite.get_parent() != null:
		_sprite.get_parent().remove_child(_sprite)
		_sprite.free()
	_sprite = null


func present() -> bool:
	return _enabled and _sprite != null and _sprite.visible


func position_now() -> Vector2:
	return _sprite.position if _sprite != null else Vector2.ZERO


func facing() -> String:
	return _facing


func frame_name() -> String:
	return _sprite.texture.resource_path.get_file().get_basename() if _sprite != null and _sprite.texture != null else ""


## She stops where she is for a few seconds, sniffing (the mud event). The walk resumes by itself.
func sniff(seconds: float = 4.0) -> void:
	_sniff_left = seconds


func _reset_trail(coco: Vector2, oliver: Vector2) -> void:
	_trail = PackedVector2Array([coco, oliver])
	_trail_start = 0.0
	_total = coco.distance_to(oliver)
	_s = 0.0


func _physics_process(delta: float) -> void:
	if not _enabled or _host == null or _host.get("player") == null:
		return
	_check -= delta
	if _check <= 0.0:
		_check = 0.5
		_sprite.visible = quest_on()
	# She keeps pace with the walking speed setting: her top speed and her steps scale with it (1.0 at Normal).
	var pace := HudEvents.walk_multiplier()
	var oliver: Vector2 = _host.player.position
	var last := _trail[_trail.size() - 1]
	var moved := oliver.distance_to(last)
	if moved > JUMP:
		_reset_trail(oliver + Vector2(-30, 10), oliver)
	elif moved >= STEP:
		_trail.append(oliver)
		_total += moved
	# Her target: LAG of path behind Oliver. Speed grows with the gap, up to a little faster than he walks.
	var target := maxf(_total - LAG, _s)
	var before := _sprite.position
	if _sniff_left > 0.0:
		_sniff_left -= delta
	else:
		var gap := target - _s
		if gap > 0.5:
			_s += minf(gap * CATCH_UP * delta, MAX_SPEED * pace * delta)
	_place()
	var step := _sprite.position - before
	moving = step.length() > 0.2 and delta > 0.0 and step.length() / delta > 8.0
	if moving:
		if absf(step.x) > absf(step.y):
			_facing = "east" if step.x > 0.0 else "west"
		else:
			_facing = "south" if step.y > 0.0 else "north"
		_anim += delta * FPS * pace
	else:
		_anim = 0.0
	_apply()
	_trim()


## The point of the trail at length _s from its start.
func _place() -> void:
	var walked := 0.0
	var point := _trail[0]
	for i in range(1, _trail.size()):
		var seg := _trail[i - 1].distance_to(_trail[i])
		if walked + seg >= _s:
			var t := 0.0 if seg <= 0.0 else (_s - walked) / seg
			point = _trail[i - 1].lerp(_trail[i], t)
			_sprite.position = point
			return
		walked += seg
		point = _trail[i]
	_sprite.position = point


## Forgets the part of the trail she has passed.
func _trim() -> void:
	if _trail.size() < 24:
		return
	var drop := 0
	var walked := 0.0
	for i in range(1, _trail.size()):
		var seg := _trail[i - 1].distance_to(_trail[i])
		if walked + seg > _s or i >= _trail.size() - 2:
			break
		walked += seg
		drop = i
	if drop > 0:
		_trail = _trail.slice(drop)
		_s -= walked
		_total -= walked


func _apply() -> void:
	if not moving and _textures.has(_facing + "idle"):
		_sprite.texture = _textures[_facing + "idle"]
		return
	var frame := int(_anim) % STEPS if moving else 0
	_sprite.texture = _textures[_facing + str(frame)]
