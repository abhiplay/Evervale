extends Node
## Amelia, beside Oliver wherever the story has them together (no class_name; load it by path). exterior_home.gd, the base of every walkable
## scene, adds one to each: on the trail and in the cabin while a mission they share is on, in the old garden at the end, and in the community
## garden while they look through the shed and while she raises the plants there. Otherwise he is alone, and she is at home with things of her own to do (amelia_at_home.gd).
## Whatever the scene, she is also there as soon as she speaks, and stays until he leaves it: her words never come from nobody.
##
## She walks along Oliver's own steps, LAG behind him, so she only stands where he could; she has no collision and never blocks him, a door
## or a click. While a set scene has its own Amelia (the opening, "Our New Home", the ending) this one steps aside and takes over from there.

const NAME := PlayerCharacter.COMPANION_NAME
## The missions they go on together, from the marks on the trail to the old garden at dusk.
const SHARED := ["EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"]
## How far behind him she walks, as a share of her height.
const LAG := 0.62
## A little faster than he walks, to catch up.
const HURRY := 1.25
## A jump of his bigger than this in one frame is a teleport: she starts again beside him.
const JUMP := 160.0
## Once he has stood still this long she steps out from behind him, to his side.
const STEP_ASIDE_AFTER := 0.3

var figure: Node2D
## True while a side quest shows her in a picture of its own (side_quests.gd, "seat").
var aside := false
var _host: Node2D
var _sprite: CharacterSprite
var _trail: Array[Vector2] = []
var _lag := 60.0
var _spoke := false
var _check := 0.0
## How long he has stood still, and the place at his side she is stepping to then (INF: none).
var _still := 0.0
var _aside := Vector2.INF


func _init(host: Node2D = null) -> void:
	_host = host
	name = "AmeliaCompanion"


## Whether the story has her with him in this scene now.
static func together(scene_id: String) -> bool:
	var mission: String = MissionTracker.active_mission()
	match scene_id:
		"campground": # the night by the fire (S12)
			return SaveSystem.state.world_state.get("camp_photo", false) == true and MissionTracker.active_side().has("S12")
		"town_hall": # the evening of the names (S13)
			return load("res://scripts/side_quests.gd").night_in(scene_id)
		"community_garden":
			return load("res://scripts/memory_tray.gd").is_on() or load("res://scripts/shed_stranger.gd").together()
		"college", "silas_study": # the professor, the photograph, and what he keeps upstairs
			return mission in SHARED and (mission == "EV-MQ-008" or load("res://scripts/silas.gd").hides())
		"temple_courtyard":
			return mission == "EV-MQ-011"
		"town_square":
			return load("res://scripts/lantern_evening.gd").is_on()
	return mission in SHARED and (scene_id in ["forest", "hale_cabin_interior"] or scene_id.begins_with("woodland_"))


func _ready() -> void:
	figure = Node2D.new()
	figure.name = "Amelia"
	figure.z_index = 0 if _host.DEPTH_SORTED else 5
	figure.visible = false
	_sprite = CharacterSprite.new()
	_sprite.name = "Walker"
	_sprite.animations_path = PlayerCharacter.COMPANION_ANIMATIONS
	_sprite.character_scale = _host.PLAYER_SCALE * PlayerCharacter.COMPANION_SIZE
	figure.add_child(_sprite)
	_host.add_figure(figure)
	_lag = CharacterSprite.FIGURE_HEIGHT * _sprite.character_scale * LAG
	_look()


## She has something of her own to do now, and does not stay with him any longer.
func leave_him() -> void:
	_spoke = false


func _physics_process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0 or _host.scene_dialogue.is_open:
		_check = 0.2
		_look()
	if figure.visible:
		_follow(delta)


## Shows or hides her.
func _look() -> void:
	if _host.scene_dialogue.is_open and _host.scene_dialogue._speaker == NAME:
		_spoke = true
	var other := _other_amelia()
	var here: bool = other == null and not aside and not (_host.has_node("AmeliaExplores") and load("res://scripts/amelia_explores.gd").is_on()) and (_spoke or together(_host.SCENE_ID))
	if other != null:
		figure.position = other.global_position - _host.global_position # where the set scene leaves her
	elif here and not figure.visible:
		if figure.position == Vector2.ZERO or figure.position.distance_to(_host.player.position) > _lag * 2.5:
			figure.position = _spot_beside()
		_trail = [_host.player.position]
		_sprite.face(_host.sprite.facing)
	figure.visible = here
	if here:
		figure.add_to_group("figures") # NameTags knows her by her walk sheets
	else:
		if figure.is_in_group("figures"):
			figure.remove_from_group("figures")


## The figure of her that a set scene has made, or the one at home with her chores, or null.
func _other_amelia() -> Node2D:
	var at_home := _host.get_node_or_null("AmeliaAtHome")
	if at_home != null and at_home.figure != null and at_home.figure.visible:
		return at_home.figure
	var exploring := _host.get_node_or_null("AmeliaExplores")
	if exploring != null and exploring.figure != null and exploring.figure.visible:
		return exploring.figure
	for sprite in _host.find_children("*", "CharacterSprite", true, false):
		if sprite != _sprite and sprite != _host.sprite and sprite.animations_path == PlayerCharacter.COMPANION_ANIMATIONS and sprite.is_visible_in_tree():
			return sprite
	return null


func _follow(delta: float) -> void:
	var him: Vector2 = _host.player.position
	if _trail.is_empty() or him.distance_to(_trail[-1]) > JUMP:
		figure.position = _spot_beside()
		_trail = [him]
		_aside = Vector2.INF
	elif him != _trail[-1]:
		_trail.append(him)
		_still = 0.0
		_aside = Vector2.INF
	else:
		_still += delta
	if _still >= STEP_ASIDE_AFTER and _aside == Vector2.INF and absf(figure.position.x - him.x) < _lag * 0.7:
		_aside = _side_spot(him)
		_still = 0.0 if _aside == Vector2.INF else _still # no room: look again a little later
		if _aside != Vector2.INF:
			_trail = [him]
	if _aside != Vector2.INF:
		var towards := _aside - figure.position
		figure.position = figure.position.move_toward(_aside, _host.PLAYER_SPEED * HudEvents.walk_multiplier() * 0.8 * delta)
		if towards.length() > 0.5:
			_sprite.update_movement(towards.normalized())
		else:
			_sprite.face(him - figure.position if _host.scene_dialogue.is_open else _host.sprite.facing)
		return
	var gap := -_lag
	var from := figure.position
	for point in _trail:
		gap += from.distance_to(point)
		from = point
	var left := minf(gap, _host.PLAYER_SPEED * HudEvents.walk_multiplier() * HURRY * delta)
	var before := figure.position
	while left > 0.0 and not _trail.is_empty():
		var step := figure.position.distance_to(_trail[0])
		if step > left:
			figure.position = figure.position.move_toward(_trail[0], left)
			break
		figure.position = _trail[0]
		left -= step
		if _trail.size() == 1:
			break
		_trail.remove_at(0)
	var moved := figure.position - before
	if moved.length() > 0.05:
		_sprite.update_movement(moved.normalized())
	elif _host.scene_dialogue.is_open:
		_sprite.face(him - figure.position)
	else:
		_sprite.update_movement(Vector2.ZERO)


## A place at his left or right that she can walk straight to, the nearer one first; INF when neither is free.
func _side_spot(him: Vector2) -> Vector2:
	var first := 1.0 if figure.position.x >= him.x else -1.0
	for side in [first, -first]:
		var spot := him + Vector2(side * _lag, 0.0)
		if _inside(spot) and _clear(him, spot) and _clear(figure.position, spot):
			return spot
	return Vector2.INF


func _clear(from: Vector2, to: Vector2) -> bool:
	return [0.25, 0.5, 0.75, 1.0].all(func(share): return _host.click_walker.fits(from.lerp(to, share)))


## Open ground beside or behind him with nothing between them; his own spot when there is none (she steps out of it as he walks on).
func _spot_beside() -> Vector2:
	var him: Vector2 = _host.player.position
	var back: Vector2 = -_host.sprite.facing
	for turn in [90.0, -90.0, 45.0, -45.0, 0.0, 135.0, -135.0]:
		var spot := him + back.rotated(deg_to_rad(turn)) * _lag
		if _inside(spot) and _clear(him, spot):
			return spot
	return him


func _inside(spot: Vector2) -> bool:
	return Rect2(Vector2.ZERO, _host.IMAGE_SIZE).grow(-_lag * 0.3).has_point(spot)
