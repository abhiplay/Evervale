extends Node2D
## The cabin door in W06 (EV-MQ-006, docs/FULL_GAME_BUILD_PLAN.md section 5). A phase node of the Woodland scene, attached by the
## "scripts" key of data/woodland/W06.json (no class_name; load it by path).
##
## The door is an action, not an exit. It is locked until The Cabin on the Map is on; then the key from the trail cache unlocks it
## (cabin_door_opened), and every later use goes inside. The door's words before that are the data's own lines.

const MISSION := "EV-MQ-006"
const DOOR_ID := "W06_door"
const ACTION := "cabin:door"
const KEY_ITEM := "trail_cache_key"
const FLAG_OPENED := "cabin_door_opened"
const INTERIOR := "res://scenes/HaleCabinInterior.tscn"
const INTERIOR_SPAWN := "from_W06"

const LABEL_LOCKED := "Cabin door"
const LABEL_UNLOCK := "Try the key"
const LABEL_ENTER := "Go inside"
const LINES_UNLOCK := ["The key from the trail cache turns in the lock. The door gives."]

const RING := Color(0.95, 0.88, 0.65, 0.5)
## The middle of the door in the picture.
const DOOR_CENTRE := Vector2(714, 492)

var scene
var _timer := 0.0
var _ring := false


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	_tick()


## Every line and label the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [LABEL_LOCKED, LABEL_UNLOCK, LABEL_ENTER] + LINES_UNLOCK


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.2:
		_timer = 0.0
		_tick()


static func is_opened() -> bool:
	return SaveSystem.state.world_state.get(FLAG_OPENED, false) == true


## True when the key can be used: the mission is on (or done), the door is still locked and Oliver carries the key.
static func can_unlock() -> bool:
	var started: bool = MissionTracker.active_mission() == MISSION or SaveSystem.state.completed_missions.has(MISSION)
	return started and not is_opened() and int(SaveSystem.state.inventory.get(KEY_ITEM, 0)) > 0


## The scene rebuilds its list of interactables, so the door is looked up by id each time.
func _tick() -> void:
	var item: Dictionary = scene._item_by_id(DOOR_ID)
	if not item.is_empty():
		item["action"] = ACTION
		item["label"] = LABEL_ENTER if is_opened() else LABEL_UNLOCK if can_unlock() else LABEL_LOCKED
	var ring: bool = can_unlock() or (is_opened() and MissionTracker.active_mission() == MISSION)
	if ring != _ring:
		_ring = ring
		queue_redraw()


## Returns "enter", "unlocked" or "locked"; "" for an action that is not the door's.
func act(action: String) -> String:
	if action != ACTION:
		return ""
	if is_opened():
		scene._go_to(INTERIOR, INTERIOR_SPAWN)
		return "enter"
	if can_unlock():
		SaveSystem.state.world_state[FLAG_OPENED] = true
		SaveSystem.save_game()
		MissionTracker.update()
		_tick()
		scene.scene_dialogue.say("Oliver", LINES_UNLOCK)
		return "unlocked"
	scene._talk(DOOR_ID)
	return "locked"


func _draw() -> void:
	if _ring:
		draw_arc(DOOR_CENTRE, 26.0, 0.0, TAU, 40, RING, 2.0, true)
