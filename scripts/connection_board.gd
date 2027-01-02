extends Node2D
## The evidence laid out on the cabin table (EV-MQ-011 step 1, docs/FULL_GAME_BUILD_PLAN.md section 8). A child of the cabin interior
## (hale_cabin_interior.gd, PHASE_SCRIPTS; no class_name, load it by path).
##
## While the mission is on and the truth is not yet understood it borrows the table: the table's own interactable gets the action
## "board:lay", and the cabin leaves it alone meanwhile. Each use opens the first of the three puzzles that is not solved.

const Puzzle = preload("res://scripts/puzzle.gd")

const MISSION := "EV-MQ-011"
const TRUTH := "evflag_090_truth_understood"
const TABLE := "cabin_table"
const ACTION := "board:lay"
const LABEL := "Lay out the evidence"
const PUZZLES := ["EV-PZ-006-A", "EV-PZ-006-B", "EV-PZ-006-C"]
const CONNECTED := ["EV-PH-05", "EV-CL-002", "EV-CL-007", "EV-PH-04", "EV-CL-005", "EV-CL-006", "EV-CL-008"]
const TRUTH_SPEAKER := "Amelia"
const TRUTH_LINES := [{"text": "The girl in the photographs, the woman in the hood. Oliver, it's the same person.", "tense": "shock"}, "The daughter. Silas knew she was alive."]
const RING := Color(0.95, 0.88, 0.65, 0.55)

var scene
var _timer := 0.0
var _ringed := false


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	if scene == null:
		scene = get_parent()
	if _understood():
		_connect_evidence()
	_tick()


static func all_text() -> Array:
	return [LABEL, TRUTH_SPEAKER, TRUTH_LINES]


func _understood() -> bool:
	return SaveSystem.state.world_state.get(TRUTH, false) == true


func is_on() -> bool:
	return MissionTracker.active_mission() == MISSION and not _understood()


## The first puzzle still to solve, "" when all three are.
func next_puzzle() -> String:
	for id in PUZZLES:
		if not Puzzle.solved(id):
			return id
	return ""


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.15:
		_timer = 0.0
		_tick()


func _tick() -> void:
	# Not while the puzzle screen is still closing, or while somebody is speaking.
	if is_on() and next_puzzle() == "" and scene._free():
		_understand()
	for item in scene.interactables:
		if item.id != TABLE:
			continue
		if is_on():
			item["action"] = ACTION
			item["label"] = LABEL
		elif String(item.action).begins_with("board:"):
			item["action"] = scene.SPOTS[TABLE].action
			item["label"] = scene._label_of(TABLE)
	if _ringed != is_on():
		_ringed = is_on()
		queue_redraw()


## Returns what happened, or "" for an action that is not the board's.
func act(action: String) -> String:
	if action != ACTION:
		return ""
	if not is_on() or next_puzzle() == "":
		return "nothing"
	HudEvents.puzzle_requested.emit(next_puzzle())
	return next_puzzle()


## The flag first; _ready() connects again whatever a save made in between is missing.
func _understand() -> void:
	SaveSystem.state.world_state[TRUTH] = true
	SaveSystem.save_game()
	_connect_evidence()
	MissionTracker.update()
	_say()


func _connect_evidence() -> void:
	for id in CONNECTED:
		SaveSystem.set_evidence_status(id, "connected")


func _say() -> void:
	scene.scripted = true
	scene.scene_dialogue.story_moment()
	await scene.scene_dialogue.say(TRUTH_SPEAKER, TRUTH_LINES)
	scene.scripted = false


func _draw() -> void:
	if _ringed:
		draw_arc(scene.SPOTS[TABLE].ring, 30.0, 0.0, TAU, 48, RING, 2.0, true)
