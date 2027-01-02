extends SceneTree
## Writes a save from the end of Act I (Signs on the Trail done, the Hale cabin next), for playing Act II by hand
## (docs/FULL_GAME_BUILD_PLAN.md D21 and section 12). It lives outside tests/ on purpose: a script there would only ever reach the
## test save. Close the game first, and run it yourself; nothing else runs it.
##
##   Godot --headless --path . -s res://tools/act1_end_save.gd               your save is copied to BACKUP, then replaced
##   Godot --headless --path . -s res://tools/act1_end_save.gd -- restore    your save comes back; the playtest is kept in PLAYED
##
## It never writes over a BACKUP that is already there: that one may be the only copy of the real progress.

const SAVE := "user://evervale_save.json"
const BACKUP := "user://evervale_save.before_playtest.json"
const PLAYED := "user://evervale_save.playtest.json"


func _initialize() -> void:
	await process_frame
	var restoring := "restore" in OS.get_cmdline_user_args()
	var problem := ""
	if restoring:
		problem = restore(SAVE, BACKUP, PLAYED)
	else:
		problem = prepare(SAVE, BACKUP, at_end(root.get_node("/root/SaveSystem").new_game_state()))
	if problem != "":
		printerr("Stopped. " + problem)
	elif restoring:
		print("Your own save is back. The playtest is kept in " + ProjectSettings.globalize_path(PLAYED))
	else:
		print("The end of Act I is saved. Start the game and choose Continue.")
		if FileAccess.file_exists(BACKUP):
			print("Your own save is kept in " + ProjectSettings.globalize_path(BACKUP) + "\nBring it back with: -s res://tools/act1_end_save.gd -- restore")
	quit(0 if problem == "" else 1)


# ---------------------------------------------------------------- the files

## Copies a file and reads the copy back. "" when it is the same, otherwise what went wrong.
static func _copy(from: String, to: String) -> String:
	if DirAccess.copy_absolute(from, to) != OK or FileAccess.get_file_as_bytes(from) != FileAccess.get_file_as_bytes(to):
		return "%s could not be copied to %s." % [from, to]
	return ""


## Backs the save up, then writes the state in its place. "" when it worked.
static func prepare(save: String, backup: String, state: Dictionary) -> String:
	if FileAccess.file_exists(backup):
		return "A backup from an earlier playtest is still there (%s). Restore it first." % ProjectSettings.globalize_path(backup)
	if FileAccess.file_exists(save):
		var problem := _copy(save, backup)
		if problem != "":
			return problem
	var file := FileAccess.open(save, FileAccess.WRITE)
	if file == null:
		return "%s could not be written." % save
	file.store_string(JSON.stringify(state, "\t"))
	file.close()
	return ""


## Keeps the playtest save aside and puts the backup back. The backup goes only when the save is the same as it. "" when it worked.
static func restore(save: String, backup: String, played: String) -> String:
	if not FileAccess.file_exists(backup):
		return "There is no backup to restore (%s)." % ProjectSettings.globalize_path(backup)
	if FileAccess.file_exists(save):
		var problem := _copy(save, played)
		if problem != "":
			return problem
	var problem := _copy(backup, save)
	if problem != "":
		return problem
	DirAccess.remove_absolute(backup)
	return ""


# ---------------------------------------------------------------- the state

## The save after A Name from the Past (EV-MQ-004), as the Act I flow tests leave it. `base` is SaveSystem.new_game_state().
static func before_trail(base: Dictionary) -> Dictionary:
	var state := base.duplicate(true)
	state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004"]
	state.cutscenes_viewed = ["CS-003"]
	state.discovered_locations = ["home", "town_square", "greenhouse"]
	state.character_trust = {"amelia_bennett": 25, "henry_collins": 5, "townsman_business": 5}
	state.day = 2
	state.inventory["seed_packet_old"] = 1
	for id in ["EV-CL-001", "EV-CL-002", "EV-CL-003", "EV-CL-004"]:
		state.collected_clues.append(id)
		state.evidence[id] = {"status": "discovered", "points": [], "hints": 0}
	state.evidence["EV-PH-01"] = {"status": "examined", "points": [], "hints": 0}
	var world: Dictionary = state.world_state
	for flag in [
			# A New Home, A Garden of Our Own, The Forgotten Shed
			"moving_asked", "boxes_moved", "met_townsman", "met_townswoman", "first_evening", "supper_done", "first_night_done", "garden_asked", "cafe_welcome_done", "evt010_ready", "garden_decorated", "garden_flowers_done", "garden_plot_watered", "garden_quest_given",
			"henry_shed_told", "mud_event_done", "mud_started", "recipe_garden_tonic", "shed_can_returned", "shed_flower_seen",
			"shed_journal_read", "shed_opened", "shed_photo_seen",
			# A Name from the Past
			"board_read", "cabin_lead_known", "elder_cabin_told", "elder_spoken", "fav_lamp_given", "fav_message_given",
			"fav_poster_given", "favour_fav_lamp_done", "favour_fav_message_done", "hale_path_done", "memories_heard",
			"memory_henry_heard", "memory_lapse_seen", "memory_rose_heard", "memory_townsman_heard", "name_from_past_rewarded",
			"northern_trail_rumour", "silas_asked"]:
		world[flag] = true
	world.merge({
		"opening_stage": "done", "house_task": "done",
		"garden_flowers": ["wildflower_bluebell", "wildflower_daisy", "wildflower_lavender"], "garden_sockets": ["1", "2", "3"],
		"mud_seen": ["footprints", "fabric", "tree"], "favours_done": 2, "favours_paid": ["fav_lamp", "fav_message"],
		"memories_heard_count": 3, "map_events_seen": ["evelyn_welcome"],
		"messages": [{"from": "Evelyn", "id": "evelyn_welcome", "text": "Come into town when you are ready."}],
		"talked_to": ["coco", "charlie", "henry_collins", "rose_west"],
		"visited_scenes": ["cafe", "exterior_home", "bedroom_upstairs", "town_square", "forest", "community_garden"],
	}, true)
	return state


## The save at the end of Act I: the trail's marks, its puzzle and what the cache held (tests/whole_game_test.gd plays this part and
## compares).
static func at_end(base: Dictionary) -> Dictionary:
	var state := before_trail(base)
	state.completed_missions.append("EV-MQ-005")
	state.active_missions = ["EV-MQ-006"]
	state.current_chapter = 2
	state.character_trust.amelia_bennett += 5
	state.inventory["trail_cache_key"] = 1
	state.inventory["cabin_map_partial"] = 1
	state.inventory["clearing_tool"] = 1
	for flag in ["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen", "puzzle_pz001_solved", "trail_cache_opened",
			"trail_signs_rewarded", "old_saw_found", "woodland_west_open", "trail_hollow_found", "north_trail_open", "cabin_route_known"]:
		state.world_state[flag] = true
	state.world_state["puzzles"] = {"EV-PZ-001": {"solved": true, "attempts": 1, "hints": 0, "state": ["leaf", "fence", "lens"]}}
	state.world_state.visited_scenes.append_array(["woodland_W03", "woodland_W04", "woodland_W05"])
	return state
