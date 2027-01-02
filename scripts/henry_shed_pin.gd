extends Node
## Henry's tip about the old shed (A Garden of Our Own). His words and his flag are in data/people.json (the Town Square
## entry shown once garden_quest_given is set and gone once henry_shed_told is set); ScenePeople sets the flag when he is
## talked to. This node only adds what people.json cannot say: once the flag turns on in this scene and his conversation has closed, the notification that the Community
## Garden is now on the map, a save and a mission update. Added to the Town Square with one line:
##   add_child(load("res://scripts/henry_shed_pin.gd").new())

const NOTICE := "Map pin added: Community Garden"

var _told := false


func _ready() -> void:
	_told = _flag()


func _physics_process(_delta: float) -> void:
	var now := _flag()
	if now and not _told:
		# Wait for the conversation to close: the notice and the new objective come after his words.
		var host := get_parent()
		if host != null and host.get("scene_dialogue") != null and host.scene_dialogue.is_open:
			return
		_told = true
		HudEvents.notification_requested.emit(NOTICE)
		SaveSystem.save_game()
		MissionTracker.update()
	elif not now:
		_told = false


func _flag() -> bool:
	return SaveSystem.state.world_state.get("henry_shed_told", false) == true
