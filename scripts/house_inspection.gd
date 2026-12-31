class_name HouseInspection
extends Node
## The look around the house, for the scene it is added to. Once Evelyn has left, each area says its lines the first time
## the player walks into it. When every area has been seen the task is done (world_state "house_task"). Areas and words are
## in data/home_events.json. The objective is shown by the HUD, through HudEvents. (The loose floorboard and the hidden box
## that used to follow were retired; see docs/DESIGN_DELTA.md.)

const DATA_PATH := "res://data/home_events.json"
## The player is Oliver. Amelia looks around by herself, and comes to him for the finds that have a "reply" (amelia_explores.gd).
const SPEAKER := "Oliver"
const HIGHLIGHT_COLOUR := Color("#e8c77a")
## A floating question mark over each place not yet looked at: its radius, how far it sits below the place's top edge, how
## far it bobs, and the size of the mark.
const MARKER_RADIUS := 15.0
const MARKER_TOP := 24.0
const MARKER_BOB := 8.0
const MARKER_FONT := 22

var _host: Node2D
var _data: Dictionary
var _busy := false
## The question mark over each place not yet looked at, by the place's id. Only this scene's places have one.
var _markers := {}
## The task the objective and the marks were last drawn for, so a change made elsewhere (the opening) is picked up.
var _shown_task := ""


func _init(host: Node2D) -> void:
	_host = host
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))


func _ready() -> void:
	_refresh()


func _physics_process(_delta: float) -> void:
	# The look around can start in another script (the opening), so the objective and the marks follow the task here too.
	if _task() != _shown_task:
		_refresh()
	if _busy or _host.scripted or _host.transitioning or _host.scene_dialogue.is_open:
		return
	if _task() != "active":
		return
	var here: Vector2 = _host.player.position
	for area in _data.areas:
		if area.scene == _host.SCENE_ID and not _seen().has(area.id) and _rect(area.rect).has_point(here):
			_visit(area)
			return


## Says the area's lines. The area counts as seen only once they have finished, so a line cut short by closing the
## game is said again next time.
func _visit(area: Dictionary) -> void:
	_busy = true
	var amelia := _host.get_node_or_null("AmeliaExplores")
	if amelia != null and area.has("reply"):
		amelia.come(area)
	await _host.scene_dialogue.say(SPEAKER, area.lines)
	_seen().append(area.id)
	var finished := _seen_all()
	if finished:
		_state()["house_task"] = "done"
	SaveSystem.save_game()
	_refresh()
	if finished:
		await _host.scene_dialogue.say(SPEAKER, _data.done_lines)
	_busy = false


## Tells the HUD what the objective is now. The objective follows the story's missions (MissionTracker): during the look
## around it is M01's count of places checked. Updating also completes any mission this change finished.
func _refresh() -> void:
	_shown_task = _task()
	MissionTracker.update()
	HudEvents.places_changed.emit(_places())
	_sync_markers()


## The places to look at while the look around is on: each with its label, and whether the player has looked at it. Before it
## starts, and once it is done, there are none.
func _places() -> Array:
	var places: Array = []
	if _task() != "active":
		return places
	for area in _data.areas:
		places.append({"label": area.label, "seen": _seen().has(area.id)})
	return places


## Gives each place of this scene that has not been looked at yet a floating question mark, while the look around is on, and
## takes it away once the place has been seen or the look around is over.
func _sync_markers() -> void:
	var active := _task() == "active"
	for area in _data.areas:
		if area.scene != _host.SCENE_ID:
			continue
		var wanted: bool = active and not _seen().has(area.id)
		if wanted and not _markers.has(area.id):
			_markers[area.id] = _add_marker(area)
		elif not wanted and _markers.has(area.id):
			var marker: Node2D = _markers[area.id]
			_markers.erase(area.id)
			_remove_marker(marker)


## Takes a mark away together with the sparkle that goes with it.
func _remove_marker(marker: Node2D) -> void:
	if marker.has_meta("glint"):
		marker.get_meta("glint").queue_free()
	marker.queue_free()


## A question mark in a gold ring, floating just inside the place's top edge, bobbing gently up and down.
func _add_marker(area: Dictionary) -> Node2D:
	var rect := _rect(area.rect)
	var marker := Node2D.new()
	marker.name = "Marker_" + area.id
	# Above the furniture and the player, so the mark is never hidden behind them.
	marker.z_index = 20
	var base := Vector2(rect.get_center().x, rect.position.y + MARKER_TOP)
	marker.position = base
	marker.draw.connect(_draw_marker.bind(marker))
	_host.add_child(marker)
	marker.queue_redraw()
	# The sparkle sits on the place itself, not on the bobbing mark, so it flickers where the thing is.
	var glint := Glint.new()
	glint.position = rect.get_center()
	_host.add_child(glint)
	marker.set_meta("glint", glint)
	var bob := marker.create_tween().set_loops()
	bob.tween_property(marker, "position", base + Vector2(0, -MARKER_BOB), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(marker, "position", base, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return marker


func _draw_marker(marker: Node2D) -> void:
	marker.draw_circle(Vector2.ZERO, MARKER_RADIUS, Color(0.12, 0.08, 0.05, 0.8))
	marker.draw_arc(Vector2.ZERO, MARKER_RADIUS, 0.0, TAU, 32, HIGHLIGHT_COLOUR, 2.0)
	var font := ThemeDB.fallback_font
	marker.draw_string(font, Vector2(-MARKER_RADIUS, MARKER_FONT * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, MARKER_RADIUS * 2.0, MARKER_FONT, HIGHLIGHT_COLOUR)


func _state() -> Dictionary:
	return SaveSystem.state.world_state


func _task() -> String:
	return _state().get("house_task", "")


func _seen() -> Array:
	var state := _state()
	if not state.has("house_seen"):
		state["house_seen"] = []
	return state["house_seen"]


func _seen_all() -> bool:
	for area in _data.areas:
		if not _seen().has(area.id):
			return false
	return true


func _rect(values: Array) -> Rect2:
	return Rect2(values[0], values[1], values[2], values[3])
