extends Node
## Henry's tip about the old shed (A Garden of Our Own). His words and his flag are in data/people.json (the Town Square
## entry shown once garden_quest_given is set and gone once henry_shed_told is set); ScenePeople sets the flag when he is
## talked to. This node only adds what people.json cannot say: a floating '?' over Henry while his quest conversation is
## on offer, and, once the flag turns on in this scene and his conversation has closed, the notification that the Community
## Garden is now on the map, a save and a mission update. Added to the Town Square with one line:
##   add_child(load("res://scripts/henry_shed_pin.gd").new())

const NOTICE := "Map pin added: Community Garden"
const HENRY := "Person_henry_collins"
const MARKER_COLOUR := Color("#e8c77a")
const MARKER_RADIUS := 13.0
const MARKER_FONT := 19
## How far above Henry's feet the mark floats (his picture height is about this) and how far it bobs.
const MARKER_ABOVE := 14.0
const MARKER_BOB := 7.0

var _told := false
var _marker: Node2D


func _ready() -> void:
	_told = _flag()
	_sync_marker()


func _physics_process(_delta: float) -> void:
	var now := _flag()
	if now and not _told:
		# Wait for the conversation to close: the notice and the new objective come after his words.
		var host := get_parent()
		if host != null and host.get("scene_dialogue") != null and host.scene_dialogue.is_open:
			_sync_marker()
			return
		_told = true
		HudEvents.notification_requested.emit(NOTICE)
		SaveSystem.save_game()
		MissionTracker.update()
	elif not now:
		_told = false
	_sync_marker()


## The mark is on while Henry's quest conversation is on offer: the quest is given and he has not yet told them.
func _marker_wanted() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return world.get("garden_quest_given", false) == true and not _flag()


func _sync_marker() -> void:
	var host := get_parent()
	var figure: Node2D = null
	if host != null:
		figure = host.find_child(HENRY, true, false) as Node2D
	var wanted := figure != null and _marker_wanted()
	if wanted and _marker == null:
		_marker = _add_marker(host, figure)
	elif not wanted and _marker != null:
		_marker.queue_free()
		_marker = null


## A question mark in a gold ring above Henry's head, bobbing gently (the look of the house inspection's marks).
func _add_marker(host: Node, figure: Node2D) -> Node2D:
	var marker := Node2D.new()
	marker.name = "Marker_henry_collins"
	marker.z_index = 20
	var height: float = ScenePeople.PLAYER_FRAME_HEIGHT * float(host.PLAYER_SCALE) * 0.95
	var base := figure.position + Vector2(0, -(height + MARKER_ABOVE))
	marker.position = base
	marker.draw.connect(_draw_marker.bind(marker))
	host.add_child(marker)
	marker.queue_redraw()
	var bob := marker.create_tween().set_loops()
	bob.tween_property(marker, "position", base + Vector2(0, -MARKER_BOB), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(marker, "position", base, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return marker


func _draw_marker(marker: Node2D) -> void:
	marker.draw_circle(Vector2.ZERO, MARKER_RADIUS, Color(0.12, 0.08, 0.05, 0.8))
	marker.draw_arc(Vector2.ZERO, MARKER_RADIUS, 0.0, TAU, 32, MARKER_COLOUR, 2.0)
	var font := ThemeDB.fallback_font
	marker.draw_string(font, Vector2(-MARKER_RADIUS, MARKER_FONT * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, MARKER_RADIUS * 2.0, MARKER_FONT, MARKER_COLOUR)


func _flag() -> bool:
	return SaveSystem.state.world_state.get("henry_shed_told", false) == true
