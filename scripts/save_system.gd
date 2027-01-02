extends Node
## Saves progress to user://evervale_save.json. Fields follow
## 04_evervale_world_and_systems.md section 9. Bump SAVE_VERSION and add a
## migration in _migrate() whenever the layout changes.

const SAVE_PATH := "user://evervale_save.json"
## Headless tests save here, so a test run never overwrites the player's progress.
const TEST_SAVE_PATH := "user://evervale_test_save.json"
const SAVE_VERSION := 3
## The slots the player saves into, numbered from 1, each a file of its own beside the main save. Number 0 is the main save itself: the
## game writes it as the player goes along ("Autosave"), and Continue opens it. The game never writes a slot by itself.
const SLOTS := 4

var state: Dictionary = {}
const HOME_SCENE := "res://scenes/ExteriorHome.tscn"

## The file this run saves to: SAVE_PATH, or TEST_SAVE_PATH while a test runs.
var save_path := SAVE_PATH


func _ready() -> void:
	if _running_a_test():
		save_path = TEST_SAVE_PATH
	if not load_game():
		state = new_game_state()
		# A brand-new game plays the opening scene once.
		state.world_state["opening_stage"] = "pending"
	# A spawn left over from the last session must not move the player on launch.
	state.pending_spawn = ""


func new_game_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_chapter": 1,
		"completed_missions": [],
		"active_missions": [],
		"discovered_locations": ["home"],
		"collected_clues": [],
		# Evidence records: id -> {status, points, hints} (discover_evidence).
		"evidence": {},
		"character_trust": {},
		"personal_mission_progress": {},
		"story_choices": {},
		"cutscenes_viewed": [],
		"home_decorations": [],
		"pet_states": {},
		"world_state": {},
		"inventory": {"flashlight": 1},
		"opened_items": {},
		"currency": 0,
		"day": 1,
		"current_location": "home",
		"player_position": [0, 0],
		"map_position": [],
		"pending_spawn": "",
		# The scene he is in and the way he came into it: {scene, spawn, id} (note_scene, resume_scene).
		"resume": {},
		"current_room": "living_room",
		"previous_room": "",
	}


## Starts a new save: the player's progress is replaced, and the opening plays when the game opens.
func start_new_game() -> void:
	state = new_game_state()
	state.world_state["opening_stage"] = "pending"
	save_game()
	HudEvents.inventory_changed.emit()


## Adds items to the inventory, tells the HUD, and lets the pickup be heard (MenuSounds).
func add_item(item_id: String, count: int = 1) -> void:
	var inventory: Dictionary = state.inventory
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	HudEvents.inventory_changed.emit()
	HudEvents.menu_sound.emit("pickup")


## Takes items out of the inventory (all of them when count is -1); the entry goes when none are left.
func remove_item(item_id: String, count: int = -1) -> void:
	var inventory: Dictionary = state.inventory
	var left := 0 if count < 0 else int(inventory.get(item_id, 0)) - count
	if left > 0:
		inventory[item_id] = left
	else:
		inventory.erase(item_id)
	HudEvents.inventory_changed.emit()


## Adds a clue card to the journal once, saves, and tells the player. Returns true when it was new. It is discover_evidence
## for a clue: the clue also gets an evidence record.
func add_clue(clue_id: String) -> bool:
	return _discover(clue_id, "clue")


const EVIDENCE_ORDER := ["discovered", "examined", "connected", "resolved"]


## Discovers a piece of evidence (a clue or a photograph from data/evidence.json): it gets a record with status "discovered",
## a clue joins collected_clues, the game saves and the player is told ("Journal: <title>"). Returns true when it was new.
func discover_evidence(evidence_id: String) -> bool:
	if not GameData.evidence.has(evidence_id):
		return false
	return _discover(evidence_id, str(GameData.evidence[evidence_id].get("kind", "clue")))


func _discover(evidence_id: String, kind: String) -> bool:
	var is_new_clue: bool = kind == "clue" and not state.collected_clues.has(evidence_id)
	var is_new_record: bool = not state.evidence.has(evidence_id)
	if not is_new_clue and not is_new_record:
		return false
	if is_new_record:
		state.evidence[evidence_id] = {"status": "discovered", "points": [], "hints": 0}
	if is_new_clue:
		state.collected_clues.append(evidence_id)
	# A clue already collected that only lacked its record (an old save) is brought up to date without a second notice.
	var announce := is_new_clue or kind != "clue"
	save_game()
	if announce:
		var record: Dictionary = GameData.evidence.get(evidence_id, GameData.clues.get(evidence_id, {}))
		HudEvents.notification_requested.emit("Journal: " + str(record.get("title", evidence_id)))
	HudEvents.evidence_changed.emit(evidence_id)
	return is_new_clue or is_new_record


## Marks a discovered piece of evidence examined and, with a point id, records that zoom point as looked at. Returns true
## when something changed. Evidence that is not discovered yet is left alone.
func examine_evidence(evidence_id: String, point_id: String = "") -> bool:
	if not state.evidence.has(evidence_id):
		return false
	var record: Dictionary = state.evidence[evidence_id]
	var changed := false
	if EVIDENCE_ORDER.find(str(record.get("status", ""))) < EVIDENCE_ORDER.find("examined"):
		record["status"] = "examined"
		changed = true
	if point_id != "":
		var points: Array = record.get("points", [])
		if not points.has(point_id):
			points.append(point_id)
			record["points"] = points
			changed = true
	if changed:
		save_game()
		HudEvents.evidence_changed.emit(evidence_id)
	return changed


## Raises a discovered piece of evidence to a status of EVIDENCE_ORDER (the evidence board marks what it "connected"). It never
## lowers one. Evidence that is not discovered yet, and an unknown status, are left alone. Returns true when it changed.
func set_evidence_status(evidence_id: String, status: String) -> bool:
	if not state.evidence.has(evidence_id) or not EVIDENCE_ORDER.has(status) or evidence_at_least(evidence_id, status):
		return false
	state.evidence[evidence_id]["status"] = status
	save_game()
	HudEvents.evidence_changed.emit(evidence_id)
	return true


## "discovered", "examined", "connected" or "resolved"; "" when the evidence is not known to the player.
func evidence_status(evidence_id: String) -> String:
	return str(state.evidence.get(evidence_id, {}).get("status", ""))


## True when the evidence has reached this status or a later one.
func evidence_at_least(evidence_id: String, status: String) -> bool:
	var have := EVIDENCE_ORDER.find(evidence_status(evidence_id))
	return have >= 0 and have >= EVIDENCE_ORDER.find(status)


## The zoom point ids of a piece of evidence that the player has looked at.
func evidence_points(evidence_id: String) -> Array:
	return state.evidence.get(evidence_id, {}).get("points", [])


## Adds to a character's affinity (kept in character_trust), saves, and returns the new total.
func add_affinity(character_id: String, amount: int) -> int:
	var total := int(state.character_trust.get(character_id, 0)) + amount
	state.character_trust[character_id] = total
	save_game()
	return total

func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Every scene says so when he comes into it.
func note_scene(scene: String, spawn: String, id: String) -> void:
	if scene != "":
		state.resume = {"scene": scene, "spawn": spawn, "id": id}


## The scene a loaded game goes on in, and the way in it takes (pending_spawn): where he was, by the way he had come in.
## A save from before this was kept opens the place on the map that it names.
func resume_scene() -> String:
	state.pending_spawn = ""
	if state.world_state.get("opening_stage", "") == "pending":
		return HOME_SCENE
	var kept = state.get("resume", {})
	if typeof(kept) == TYPE_DICTIONARY and ResourceLoader.exists(str(kept.get("scene", ""))):
		state.pending_spawn = str(kept.get("spawn", ""))
		return kept.scene
	var place: Dictionary = GameData.locations.get(str(state.current_location), {})
	if state.current_location != "home" and ResourceLoader.exists(str(place.get("scene", ""))):
		state.pending_spawn = str(place.get("spawn", "from_map"))
		return place.scene
	return HOME_SCENE


func save_game() -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("[SaveSystem] Could not write %s (error %d)." % [save_path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(state, "\t"))
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[SaveSystem] Save file is not valid JSON; starting a new game instead.")
		return false
	state = _migrate(parsed)
	return true


## The file of a slot (0: the main save).
func slot_path(slot: int) -> String:
	return save_path if slot == 0 else "%s_slot%d.%s" % [save_path.get_basename(), slot, save_path.get_extension()]


## What a slot holds, read without loading it. Empty when there is nothing in it or it cannot be read.
func read_slot(slot: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(slot)):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## Saves the game into a slot. The main save is written too, so Continue goes on from here.
func save_slot(slot: int) -> bool:
	if not save_game():
		return false
	if slot == 0:
		return true
	var file := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if file == null:
		push_error("[SaveSystem] Could not write %s (error %d)." % [slot_path(slot), FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(state, "\t"))
	return true


## Loads a slot. It becomes the main save as well; the slot itself stays as it is until the player saves into it again.
func load_slot(slot: int) -> bool:
	if slot == 0:
		return load_game()
	var held := read_slot(slot)
	if held.is_empty():
		return false
	state = _migrate(held)
	save_game()
	return true


func _migrate(saved: Dictionary) -> Dictionary:
	var merged := new_game_state()
	for key in saved:
		merged[key] = saved[key]
	# Version 2: the floorboard-box / 2:17 AM / laboratory storyline was retired (docs/DESIGN_DELTA.md). A version 1 save
	# loses its missions M04 and later, its CLUE-* clues, cutscenes CS-004 to CS-006 and the flags those set.
	if int(saved.get("version", 1)) < 2:
		_drop_retired_progress(merged)
	# Version 3: evidence records. An older save starts with none, and each clue it has collected is a discovered record.
	if typeof(merged.get("evidence")) != TYPE_DICTIONARY:
		merged["evidence"] = {}
	if int(saved.get("version", 1)) < 3:
		for clue_id in merged.get("collected_clues", []):
			if not merged.evidence.has(clue_id):
				merged.evidence[clue_id] = {"status": "discovered", "points": [], "hints": 0}
	merged["version"] = SAVE_VERSION
	# A save from before the opening scene existed has not played it yet.
	if not merged.world_state.has("opening_stage"):
		merged.world_state["opening_stage"] = "pending"
	# A save that finished the opening before the house look-around existed has no task for it yet.
	if merged.world_state.get("opening_stage", "") == "done" and not merged.world_state.has("house_task"):
		merged.world_state["house_task"] = "active"
	return merged


## Removes progress that belongs to the retired storyline from a save loaded from before version 2.
func _drop_retired_progress(merged: Dictionary) -> void:
	var retired_mission := RegEx.create_from_string("^M(0[4-9]|1[0-9]|2[0-5])$")
	for key in ["completed_missions", "active_missions"]:
		var kept: Array = []
		for id in merged.get(key, []):
			if retired_mission.search(str(id)) == null:
				kept.append(id)
		merged[key] = kept
	var clues: Array = []
	for id in merged.get("collected_clues", []):
		if not str(id).begins_with("CLUE-"):
			clues.append(id)
	merged["collected_clues"] = clues
	var cutscenes: Array = []
	for id in merged.get("cutscenes_viewed", []):
		if not (str(id) in ["CS-004", "CS-005", "CS-006"]):
			cutscenes.append(id)
	merged["cutscenes_viewed"] = cutscenes
	for flag in ["house_plank_found", "box_talk_done", "radio_217_heard"]:
		merged.world_state.erase(flag)
	merged.opened_items.erase("hidden_box")


## True when this run is a headless test (a script under res://tests/).
func _running_a_test() -> bool:
	for arg in OS.get_cmdline_args():
		# A script given by its absolute path counts too: localize_path turns it into its res:// path.
		if ProjectSettings.localize_path(arg).begins_with("res://tests/"):
			return true
	return false
