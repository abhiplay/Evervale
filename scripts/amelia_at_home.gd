extends Node
## Amelia at home, busy with a chore or a hobby, while Oliver goes about without her (no class_name; load it by path). exterior_home.gd adds one
## to every scene: in the house and the front garden it shows her, anywhere else it only notes that he has been out. What she does, where and
## what she says is in data/amelia_home.json. On an evening when he is asked to rest she is upstairs in her night dress instead.
## When a set scene has its own Amelia (the opening, the ending), this one is not there. amelia_companion.gd knows her figure by "figure".

const Evening = preload("res://scripts/evening.gd")
const FirstEvening = preload("res://scripts/first_evening.gd")
const ShedStranger = preload("res://scripts/shed_stranger.gd")
const DATA := "res://data/amelia_home.json"
const ART := "res://assets/characters/amelia/home/%s.png"
const NIGHT_DRESS := "res://assets/characters/amelia_night/idle/idle_%s.png"
const HOME := ["exterior_home", "home_floor1", "bedroom_upstairs"]
const TALK_ID := "amelia_home"
## Which activity she is on (its place in 'order'), and whether he has been away from home since.
const NOW := "amelia_home_now"
const AWAY := "amelia_home_away"
## The feet are on this row of her pictures, as in her walk sheets.
const FEET := 641.0

var figure: Node2D
## What she is doing here: an activity's name, "bedtime", or "" when she is not in this scene.
var doing := ""
var _host: Node2D
var _data: Dictionary
var _sprite: Sprite2D
var _body: StaticBody2D
var _item := {}
var _wait := 0.0
var _time := 0.0
var _said := 0
var _open := false


func _init(host: Node2D = null) -> void:
	_host = host
	name = "AmeliaAtHome"


## What she is doing at home now (not only in this scene).
static func activity(data: Dictionary) -> String:
	var world: Dictionary = SaveSystem.state.world_state
	if world.get("our_new_home_done", false) != true or load("res://scripts/ending_sequence.gd").is_due() \
			or ShedStranger.together(): # she has gone ahead to the Community Garden
		return ""
	if FirstEvening.is_cooking():
		return "cooking"
	if FirstEvening.ask_due():
		return "planting"
	if ShedStranger.tell_due():
		return "waiting"
	if Evening.is_night():
		return "bedtime"
	if MissionTracker.active_mission() == "EV-MQ-002" and world.get("garden_flowers_done", false) == true:
		return "planting"
	return data.order[int(world.get(NOW, 0)) % data.order.size()]


func _ready() -> void:
	var world: Dictionary = SaveSystem.state.world_state
	if not _host.SCENE_ID in HOME:
		world[AWAY] = true
		set_process(false)
		return
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if world.get(AWAY, false) == true:
		world[AWAY] = false
		world[NOW] = (int(world.get(NOW, 0)) + 1) % _data.order.size()
	figure = Node2D.new()
	figure.name = "AmeliaHome"
	figure.z_index = 0 if _host.DEPTH_SORTED else 5
	figure.visible = false
	_sprite = Sprite2D.new()
	_sprite.scale = Vector2.ONE * _host.PLAYER_SCALE * PlayerCharacter.COMPANION_SIZE
	figure.add_child(_sprite)
	_host.add_figure(figure)
	_look()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_look()
	if not figure.visible or doing == "bedtime":
		return
	_time += delta
	_sprite.frame = int(_time / float(_data.activities[doing].wait)) % 2
	# Each talk has the next of her lines.
	var open: bool = _host.scene_dialogue.is_open
	if _open and not open and _host.nearby.get("id", "") == TALK_ID:
		_said += 1
		_item["lines"] = [_line()]
	_open = open


## She leaves what she is doing to come to him (CoupleTalk, which walks a figure of her from here). Where she stood, or INF when she is not here.
func come() -> Vector2:
	if figure == null or not figure.visible or doing == "bedtime":
		return Vector2.INF
	doing = ""
	_place({})
	_wait = 1.0
	return figure.position


func _look() -> void:
	var now := activity(_data)
	var part: Dictionary = _data.get(now, _data.activities.get(now, {}))
	if part.get("scene", "") != _host.SCENE_ID or _other_amelia():
		now = ""
	if now != doing:
		doing = now
		_place(part)
	# The scenes may replace their list of interactables.
	if doing != "" and not _host.interactables.has(_item):
		_host.interactables.append(_item)


## A set scene's own Amelia, or the one who came to him because she had something to say.
func _other_amelia() -> bool:
	return _host.find_children("*", "CharacterSprite", true, false).any(func(sprite):
		return sprite != _host.sprite and sprite.animations_path == PlayerCharacter.COMPANION_ANIMATIONS and sprite.is_visible_in_tree())


func _place(part: Dictionary) -> void:
	_host.interactables.erase(_item)
	if _body != null:
		_body.queue_free()
		_body = null
	figure.visible = doing != ""
	if doing == "":
		return
	figure.position = Vector2(part.pos[0], part.pos[1])
	_sprite.frame = 0
	_sprite.hframes = 1 if doing == "bedtime" else 2
	_sprite.texture = load(NIGHT_DRESS % "south_west" if doing == "bedtime" else ART % part.art)
	_sprite.offset = Vector2(0, _sprite.texture.get_height() / 2.0 - FEET)
	_item = {"id": TALK_ID, "pos": figure.position, "label": "Talk", "speaker": PlayerCharacter.COMPANION_NAME, "character": TALK_ID, "lines": [_line()]}
	if part.has("action"):
		_item["action"] = part.action
	_body = StaticBody2D.new()
	_body.name = "Feet_amelia_home"
	_body.position = figure.position
	_body.add_to_group("figures")
	_body.add_child(CharacterSprite.standing_collider(_host.PLAYER_SCALE))
	_host.add_child(_body)
	_host.click_walker.invalidate()
	var names := _host.get_node_or_null("NameTags") as NameTags
	if names == null:
		names = NameTags.new(_host)
		_host.add_child(names)
	names.add_name(figure, PlayerCharacter.COMPANION_NAME, CharacterSprite.FIGURE_HEIGHT * _sprite.scale.y)


func _line() -> Dictionary:
	var lines: Array = _data.bedtime.lines if doing == "bedtime" else _data.activities[doing].lines
	return lines[_said % lines.size()]
