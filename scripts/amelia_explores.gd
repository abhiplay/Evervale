extends Node
## Amelia looks round the new house by herself while Oliver looks round it too (no class_name; load it by path). exterior_home.gd adds one to
## the two floors. From the end of the opening to the "Our New Home" talk she goes from one thing to the next (data/amelia_explores.json),
## and comes to him only when he finds something: a place of data/home_events.json with a "reply" (house_inspection.gd calls come()).
## She has no collision and never blocks him; when he comes close she goes on to something else. While she is shown,
## amelia_companion.gd steps aside, so there is one of her.

const DATA := "res://data/amelia_explores.json"
const STAY := Vector2(3.0, 6.5)
## Her pace against Oliver's: strolling, and when he has called.
const STROLL := 0.5
const CALLED := 1.05
## Nearer than this (against her height) he is in her way, and after CROWDED seconds she moves on. A new spot is this far from him too.
const ROOM := 0.62
const CROWDED := 0.8
## She gives up coming when he has walked this far (picture pixels) from what he found.
const GONE := 330.0
## How long she stays with him after her words.
const LINGER := 1.6

var figure: Node2D
## The find she is on her way to, or {}.
var called := {}
var _host: Node2D
var _data: Dictionary
var _sprite: CharacterSprite
var _path: Array[Vector2] = []
var _look := Vector2.DOWN
var _wait := 0.0
var _crowd := 0.0
var _spot := -1
var _seen := {}
var _found_at := Vector2.ZERO
var _aim := Vector2.INF
var _here := false
var _rng := RandomNumberGenerator.new()


func _init(host: Node2D = null) -> void:
	_host = host
	name = "AmeliaExplores"


## Whether this is the time of the story when she looks round.
static func is_on() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return world.get("opening_stage", "") == "done" and world.get("house_task", "") in ["active", "done"] \
			and world.get("our_new_home_done", false) != true and not SaveSystem.state.cutscenes_viewed.has("CS-003")


func _ready() -> void:
	_rng.randomize()
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))[_host.SCENE_ID]
	figure = Node2D.new()
	figure.name = "AmeliaExploring"
	figure.z_index = 0 if _host.DEPTH_SORTED else 5
	figure.visible = false
	_sprite = CharacterSprite.new()
	_sprite.name = "Walker"
	_sprite.animations_path = PlayerCharacter.COMPANION_ANIMATIONS
	_sprite.character_scale = _host.PLAYER_SCALE * PlayerCharacter.COMPANION_SIZE
	figure.add_child(_sprite)
	_host.add_figure(figure)
	_here = not _data.has("enters")


## Where a set scene has left her: she goes on from there.
func start_at(place: Vector2) -> void:
	figure.position = place
	_wait = 1.2


## Oliver has found something (an area with a "reply"): she comes to him.
func come(area: Dictionary) -> void:
	if not is_on():
		return
	if not _here:
		_here = true
		figure.position = Vector2(_data.enters[0], _data.enters[1])
	called = area
	_found_at = _host.player.position
	_aim = Vector2.INF
	_path = []


func _physics_process(delta: float) -> void:
	var on := _here and is_on() and not _set_scene_has_her()
	if on != figure.visible:
		figure.visible = on
		if on:
			figure.add_to_group("figures") # NameTags knows her by her walk sheets
			if figure.position == Vector2.ZERO:
				_begin()
		else:
			figure.remove_from_group("figures")
			called = {}
	if not on or _host.transitioning:
		return
	if not called.is_empty():
		_go_to_him(delta)
	elif _host.scene_dialogue.is_open:
		_sprite.update_movement(Vector2.ZERO)
	else:
		_explore(delta)


## In the scene from the start: she is already looking at something, away from him.
func _begin() -> void:
	_choose()
	if _spot >= 0:
		figure.position = _at(_spot)
	_path = []
	_arrive()


func _explore(delta: float) -> void:
	if not _path.is_empty():
		_walk(delta, STROLL)
		if _path.is_empty():
			_arrive()
		return
	_wait -= delta
	_crowd = _crowd + delta if _near_him(figure.position) else 0.0
	if _wait <= 0.0 or _crowd > CROWDED:
		_crowd = 0.0
		_choose()


func _arrive() -> void:
	_sprite.face(_look)
	_wait = _rng.randf_range(STAY.x, STAY.y)


## The next thing to look at: one she has not seen yet, not where he is; when she has seen them all she starts again. When there is none she
## waits a little.
func _choose() -> void:
	var free := range(_data.spots.size()).filter(func(i): return i != _spot and not _near_him(_at(i)))
	_wait = 1.0
	if free.is_empty():
		return
	var new := free.filter(func(i): return not _seen.has(i))
	if new.is_empty():
		_seen.clear()
		new = free
	var next: int = new[_rng.randi() % new.size()]
	if figure.position != Vector2.ZERO:
		_path = _host.click_walker.route(figure.position, [_at(next)] as Array[Vector2])
		if _path.is_empty():
			return
	_spot = next
	_seen[next] = true
	_look = Vector2(_data.spots[next][2], _data.spots[next][3])


func _go_to_him(delta: float) -> void:
	var him: Vector2 = _host.player.position
	if him.distance_to(_found_at) > GONE:
		called = {}
		_path = []
		_wait = 0.5
		return
	if _aim == Vector2.INF or _aim.distance_to(him) > 24.0:
		_aim = him
		_path = _host.click_walker.route(figure.position, [_beside(him)] as Array[Vector2])
	if not _path.is_empty():
		_walk(delta, CALLED)
		return
	_sprite.face(him - figure.position)
	if _host.scene_dialogue.is_open or _host.scripted or HudEvents.screen_open:
		return
	var reply: Dictionary = called.reply
	called = {}
	_wait = LINGER
	_crowd = -LINGER
	_host.sprite.face(figure.position - him)
	_host.scene_dialogue.say(PlayerCharacter.COMPANION_NAME, [reply])


func _walk(delta: float, pace: float) -> void:
	var speed: float = _host.PLAYER_SPEED * pace * (HudEvents.walk_multiplier() if pace > STROLL else 1.0)
	_sprite.speed_scale = 0.7 if pace <= STROLL else 1.0
	var left := speed * delta
	var before := figure.position
	while left > 0.0 and not _path.is_empty():
		var step := figure.position.distance_to(_path[0])
		figure.position = figure.position.move_toward(_path[0], left)
		if step > left:
			break
		left -= step
		_path.remove_at(0)
	_sprite.update_movement(figure.position - before if (figure.position - before).length() > 0.11 else Vector2.ZERO)


## Free floor at his side, the nearer side first.
func _beside(him: Vector2) -> Vector2:
	var gap := _height() * ROOM
	var side := 1.0 if figure.position.x >= him.x else -1.0
	for way in [Vector2(side, 0), Vector2(-side, 0), Vector2(side, 0.7), Vector2(-side, 0.7), Vector2(0, 1), Vector2(0, -1)]:
		if _host.click_walker.fits(him + way * gap) and _host.click_walker.fits(him + way * gap * 0.5):
			return him + way * gap
	return him


func _near_him(place: Vector2) -> bool:
	return place.distance_to(_host.player.position) < _height() * ROOM * 1.15


func _height() -> float:
	return CharacterSprite.FIGURE_HEIGHT * _sprite.character_scale


func _at(spot: int) -> Vector2:
	return Vector2(_data.spots[spot][0], _data.spots[spot][1])


## A set scene has an Amelia of its own (a talk), or she is there with her chores.
func _set_scene_has_her() -> bool:
	if not _host.scripted:
		return false
	var beside: Node2D = _host.get_node("AmeliaCompanion").figure
	return _host.find_children("*", "CharacterSprite", true, false).any(func(sprite):
		return sprite != _sprite and sprite != _host.sprite and sprite.get_parent() != beside and not sprite.get_parent().is_queued_for_deletion() \
				and sprite.animations_path == PlayerCharacter.COMPANION_ANIMATIONS)
