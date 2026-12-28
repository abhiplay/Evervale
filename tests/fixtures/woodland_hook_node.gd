extends Node2D
## A phase node for tests/woodland_hooks_test.gd, attached through the "scripts" key of woodland_hooks_fixture.json. It has the
## shape every phase node has: _init(scene), act(action) -> String (empty for a prefix it does not own) and _tick().

const ITEM_ID := "T02_hook"

var scene
## Every action act() was offered, handled or not.
var offered: Array[String] = []


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	_tick()


func act(action: String) -> String:
	offered.append(action)
	return "handled" if action.begins_with("fixture:") else ""


## Puts its interactable back when the scene's list no longer has it. The blocker id is not an active one, so
## refresh_routes() really drops the item each time.
func _tick() -> void:
	for item in scene.interactables:
		if item.get("id", "") == ITEM_ID:
			return
	scene.interactables.append({"id": ITEM_ID, "pos": Vector2(700, 650), "label": "Try the hook", "action": "fixture:hook", "blocker": "not_active"})
