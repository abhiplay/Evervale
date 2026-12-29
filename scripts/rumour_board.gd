extends Node
## The village noticeboard's rumours (EV-MQ-004 A Name from the Past, data/rumours.json). While the mission is on, the Town
## Square's noticeboard is offered as a rumour board: reading it shows every rumour with a small tag (fact, only a rumour, a
## tale), sets board_read and the world flag northern_trail_rumour (the lantern light and the cabin north of the old fence).
## Outside the mission it shows the everyday notices. Either way the board itself is seen up close (NoticeboardView). This node also owns the cabin lead (cabin_lead_known), reached two
## ways, first wins, both idempotent: the elder told them (elder_cabin_told, set by her conversation in data/people.json), or
## the rumour read together with Rose's Hale talk (rose_hale_told and board_read), where Oliver puts it together himself.
## Added to the Town Square with one line:
##   add_child(load("res://scripts/rumour_board.gd").new())

const DATA_PATH := "res://data/rumours.json"
const MISSION := "EV-MQ-004"
const BOARD_ID := "noticeboard"
const BOARD_ACTION := "noticeboard"
const LEAD_NOTICE := "Map note: Arthur Hale's cabin, north of the old fence"

var _data: Dictionary = {}
var _busy := false


func _ready() -> void:
	name = "RumourBoard"
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	_sync_board()


func _physics_process(_delta: float) -> void:
	_sync_board()
	if _busy or not _active() or _dialogue_open():
		return
	_check_lead()


## Whether the mission is on: nothing here does anything otherwise.
func _active() -> bool:
	return MissionTracker.active_mission() == MISSION


func _flag(key: String) -> bool:
	return SaveSystem.state.world_state.get(key, false) == true


func _host() -> Node:
	return get_parent()


func _dialogue_open() -> bool:
	var host := _host()
	return host != null and host.get("scene_dialogue") != null and host.scene_dialogue.is_open


## The noticeboard interactable is a rumour board while the mission is on, and the everyday board otherwise.
func _sync_board() -> void:
	var host := _host()
	if host == null or host.get("interactables") == null:
		return
	for item in host.interactables:
		if item.get("id", "") != BOARD_ID:
			continue
		item["action"] = BOARD_ACTION
		item["label"] = "Read the rumour board" if _active() else "Noticeboard"


## The rumours as dialogue lines, each with its tag label in front.
func rumour_lines() -> Array:
	var labels: Dictionary = _data.get("tag_labels", {})
	var lines: Array = []
	for rumour in _data.get("rumours", []):
		lines.append("%s %s" % [labels.get(rumour.tag, ""), rumour.text])
	return lines


## The rumours as notices for the board.
func rumour_notices() -> Array:
	var labels: Dictionary = _data.get("tag_labels", {})
	return _data.get("rumours", []).map(func(rumour): return {"text": rumour.text, "note": labels.get(rumour.tag, "")})


## Reads the board: shows the rumours, sets board_read and northern_trail_rumour (flags first), then the cabin lead if Rose's
## talk was already heard. Reading again shows the rumours again and changes nothing.
func read() -> void:
	if _busy:
		return
	_busy = true
	if not _active():
		await _host().scene_dialogue.read_board("everyday", _data.get("everyday", []))
		_busy = false
		return
	var world: Dictionary = SaveSystem.state.world_state
	var first: bool = not _flag("board_read")
	world["board_read"] = true
	if _has_northern_rumour():
		world["northern_trail_rumour"] = true
	var host := _host()
	if host != null and host.get("scene_dialogue") != null:
		await host.scene_dialogue.read_board("plain", rumour_notices())
	if first:
		SaveSystem.save_game()
	MissionTracker.update()
	_busy = false
	if _active():
		await _check_lead()


func _has_northern_rumour() -> bool:
	for rumour in _data.get("rumours", []):
		if rumour.get("northern_trail", false) == true:
			return true
	return false


## Sets the cabin lead if one of its two paths now holds (the elder's, then Rose with the board), once.
func _check_lead() -> void:
	if _busy or _flag("cabin_lead_known"):
		return
	if _flag("elder_cabin_told"):
		await _grant_lead(false)
	elif _flag("rose_hale_told") and _flag("board_read"):
		await _grant_lead(true)


## Flag first, then the Oliver line when he worked it out himself, the map note, a save and a mission update.
func _grant_lead(oliver_line: bool) -> void:
	_busy = true
	SaveSystem.state.world_state["cabin_lead_known"] = true
	SaveSystem.save_game()
	var host := _host()
	if oliver_line and host != null and host.get("scene_dialogue") != null:
		host.scene_dialogue.story_moment()
		await host.scene_dialogue.say("Oliver", _data.get("oliver_lead", []))
	HudEvents.notification_requested.emit(LEAD_NOTICE)
	MissionTracker.update()
	_busy = false
