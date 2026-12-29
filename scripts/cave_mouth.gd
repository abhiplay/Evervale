extends Node
## The cave mouth of W21 (docs/FULL_GAME_BUILD_PLAN.md section 9), attached by the "scripts" key of its data (no class_name; load it
## by path). Before the ending it only shows its closed lines. Afterwards it leads into the cave, at the cave's own entrance
## spawn. It is an action, not an exit, so the woodland's map of ways stays as it is.

const Woodland = preload("res://scripts/woodland.gd")

const ROUTE := "woodland_hollow_open"
const MOUTH := "W21_hollow_mouth"
const CAVE := "res://scenes/CaveInterior.tscn"
const SPAWN := "from_entrance"
const LABEL_OPEN := "Enter the cave"

var scene


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	if scene == null:
		scene = get_parent()
	_tick()


## Every label the player can read here (tests/reveal_rule_test.gd). The lines are in data/woodland/W21.json.
static func all_text() -> Array:
	return [LABEL_OPEN]


func _physics_process(_delta: float) -> void:
	_tick()


## The scene rebuilds its list of interactables, so the mouth is looked up each time.
func _tick() -> void:
	var item: Dictionary = scene._item_by_id(MOUTH)
	if item.is_empty():
		return
	item["action"] = "cave:enter"
	if Woodland.is_open(ROUTE):
		item["label"] = LABEL_OPEN


## Returns what happened, or "" for an action that is not this node's.
func act(action: String) -> String:
	if action != "cave:enter":
		return ""
	if not Woodland.is_open(ROUTE):
		scene._talk(MOUTH)
		return "closed"
	scene._go_to(CAVE, SPAWN)
	return "enter"
