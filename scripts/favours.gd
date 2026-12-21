extends Node
## A Name from the Past (EV-MQ-004): keeps the favours and the resident memories in step. The words and the one-shot flags
## are in data/people.json (lines_when, said by ScenePeople); the favours themselves are in data/favours.json. This node
## is added to the Town Square with one line (part of the hook lines in town_square.gd):
##   add_child(load("res://scripts/favours.gd").new())
## and ScenePeople.talked_to() calls sync() in every scene (Cafe, Florist...), so nothing is lost when a favour is finished
## elsewhere. sync() is idempotent and does nothing until The Forgotten Shed is complete (EV-MQ-004 on or done):
##   - each finished favour pays its giver's trust once (world_state.favours_paid is written before the trust is paid);
##   - world_state.favours_done is the number of finished favours; favours_needed of them set hale_path_done (first
##     path wins; the journal path through Rose sets it too);
##   - memories_heard is set once any two of memory_henry_heard / memory_rose_heard / memory_townsman_heard are set
##     (world_state.memories_heard_count holds the number, for the objective text). memory_lapse_seen is set by the
##     Townsman's own conversation and is a separate condition of the mission.

const DATA_PATH := "res://data/favours.json"
const GATE := "mission_complete:EV-MQ-003"
const MEMORY_FLAGS := ["memory_henry_heard", "memory_rose_heard", "memory_townsman_heard"]
const MEMORIES_NEEDED := 2


func _ready() -> void:
	if sync():
		MissionTracker.update()


## The data file: {favours_needed, favours: [...]}. Empty when it is missing or broken.
static func load_data() -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## The favours whose done flag is set, as their ids.
static func done_ids() -> Array:
	var world: Dictionary = SaveSystem.state.world_state
	var ids: Array = []
	for favour in load_data().get("favours", []):
		if world.get(favour.done_flag, false) == true:
			ids.append(favour.id)
	return ids


## Brings the derived state up to date. True when anything changed (the caller updates the missions).
static func sync() -> bool:
	if not MissionTracker.condition_met(GATE):
		return false
	var data := load_data()
	if data.is_empty():
		return false
	var world: Dictionary = SaveSystem.state.world_state
	var changed := false
	var paid: Array = world.get("favours_paid", [])
	var done := 0
	for favour in data.get("favours", []):
		if world.get(favour.done_flag, false) != true:
			continue
		done += 1
		if not paid.has(favour.id):
			paid.append(favour.id)
			world["favours_paid"] = paid
			SaveSystem.add_affinity(str(favour.giver), int(favour.get("trust", 5)))
			changed = true
	if int(world.get("favours_done", 0)) != done:
		world["favours_done"] = done
		changed = true
	if done >= int(data.get("favours_needed", 2)) and world.get("hale_path_done", false) != true:
		world["hale_path_done"] = true
		changed = true
	var heard := 0
	for flag in MEMORY_FLAGS:
		if world.get(flag, false) == true:
			heard += 1
	if int(world.get("memories_heard_count", 0)) != heard:
		world["memories_heard_count"] = heard
		changed = true
	if heard >= MEMORIES_NEEDED and world.get("memories_heard", false) != true:
		world["memories_heard"] = true
		changed = true
	if changed:
		SaveSystem.save_game()
	return changed
