class_name MissionTracker
extends RefCounted
## The story's main missions (data/missions.json), and the HUD objective that follows them. A mission is complete once it
## is available (its availability conditions hold) and every one of its completion conditions holds. A mission with no
## completion conditions has no scripted ending yet, so it never completes on its own. Missions complete in order, so
## progress made early (the box found before the town is visited) counts as soon as the missions before it are done.
##
## Conditions, used by availability_conditions, completion_conditions and objective_steps:
##   mission_complete:<mission id>   flag:<world_state key> (true)   flag:<world_state key>=<value>
##   talked_to:<character id>        visited:<scene id>              opened:<item id>
##   cutscene:<cutscene id>          clue:<clue id>
##   day:<n> (the day is n or later)  item:<item id> (in the inventory)  location:<place id> (discovered on the map)
## Side quests (category "side") stand beside the story: one can be begun once its availability holds (can_begin_side), is on from
## begin_side() until its completion conditions hold, and never changes the story's own objective. One without completion
## conditions is not built yet and never runs.
## A mission's objective_steps are shown in order: the first step whose "until" condition does not hold yet is the
## objective; an "or" condition that holds passes the step as well. A step with an empty title hides the objective (the opening, while it plays). GameData.CONDITION_KINDS lists
## the kinds, and GameData checks the mission data against it when the game starts.


## Completes every mission whose conditions now hold, saves when one did, and shows the objective for the mission that is
## on now. Call it whenever something a condition reads has changed, and when a scene opens.
static func update() -> void:
	var completed: Array = SaveSystem.state.completed_missions
	var newly: Array[String] = []
	var changed := true
	while changed:
		changed = false
		for id in main_mission_ids() + active_side():
			if not completed.has(id) and _can_complete(id):
				completed.append(id)
				newly.append(id)
				changed = true
	var current := active_mission()
	SaveSystem.state.active_missions = [] if current == "" else [current]
	var new_chapter := _enter_chapter(current)
	if new_chapter or not newly.is_empty():
		SaveSystem.save_game()
		for id in newly:
			HudEvents.notification_requested.emit("Completed: " + str(GameData.missions[id].get("title", id)))
	show_objective()


## A mission may begin a chapter ("chapter" in its data): once it is active the story is in that chapter, and it never goes
## back. Returns true when the chapter changed.
static func _enter_chapter(mission_id: String) -> bool:
	var chapter := int(GameData.missions.get(mission_id, {}).get("chapter", 0))
	if chapter <= int(SaveSystem.state.get("current_chapter", 1)):
		return false
	SaveSystem.state["current_chapter"] = chapter
	return true


## Shows the objective of the mission that is on now, or hides it when there is none to show.
static func show_objective() -> void:
	var step := current_step()
	if str(step.get("title", "")) == "":
		HudEvents.objective_cleared.emit()
	else:
		HudEvents.objective_changed.emit(step.title, _fill(str(step.get("description", ""))), false)


## Remembers that Amelia has talked to a character, then updates the missions.
static func note_talked_to(character_id: String) -> void:
	if not GameData.characters.has(character_id):
		return
	_add_unique("talked_to", character_id)
	update()


## Remembers that Amelia has been in a scene (SCENE_ID). The caller updates the missions.
static func note_visit(scene_id: String) -> void:
	if scene_id != "":
		_add_unique("visited_scenes", scene_id)


## The main missions' ids, in story order.
static func main_mission_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in GameData.missions:
		if GameData.missions[id].get("category", "") == "main":
			ids.append(id)
	return ids


## The first main mission not yet complete whose availability holds, or "" when there is none.
static func active_mission() -> String:
	var completed: Array = SaveSystem.state.completed_missions
	for id in main_mission_ids():
		if not completed.has(id):
			return id if _all_hold(GameData.missions[id].get("availability_conditions", [])) else ""
	return ""


## The objective step to show now: {title, description}. Empty when no mission is on.
static func current_step() -> Dictionary:
	var id := active_mission()
	if id == "":
		return {}
	var mission: Dictionary = GameData.missions[id]
	for step in mission.get("objective_steps", []):
		if not condition_met(str(step.get("until", ""))) and not (step.has("or") and condition_met(str(step.or))):
			return step
	return {"title": mission.get("title", id), "description": mission.get("short_description", "")}


## The side quests that are on: begun and not complete, in the order they were begun.
static func active_side() -> Array[String]:
	var ids: Array[String] = []
	for id in SaveSystem.state.world_state.get("side_begun", []):
		if GameData.missions.has(id) and not SaveSystem.state.completed_missions.has(id):
			ids.append(id)
	return ids


## Whether a side quest can be begun now.
static func can_begin_side(id: String) -> bool:
	var mission: Dictionary = GameData.missions.get(id, {})
	return mission.get("category", "") == "side" and not (mission.get("completion_conditions", []) as Array).is_empty() \
		and not SaveSystem.state.world_state.get("side_begun", []).has(id) and _all_hold(mission.get("availability_conditions", []))


## Begins a side quest, saves and says so. False when it cannot be begun now.
static func begin_side(id: String) -> bool:
	if not can_begin_side(id):
		return false
	_add_unique("side_begun", id)
	SaveSystem.save_game()
	HudEvents.notification_requested.emit("Side quest: " + str(GameData.missions[id].title))
	update()
	return true


## The step a side quest is at, empty when it is not on.
static func side_step(id: String) -> Dictionary:
	if not active_side().has(id):
		return {}
	for step in GameData.missions[id].get("objective_steps", []):
		if not condition_met(str(step.get("until", ""))):
			return step
	return {}


static func condition_met(condition: String) -> bool:
	var kind := condition.get_slice(":", 0)
	var value := condition.substr(kind.length() + 1)
	var state: Dictionary = SaveSystem.state
	var world: Dictionary = state.world_state
	match kind:
		"mission_complete":
			return state.completed_missions.has(value)
		"flag":
			if value.contains("="):
				return str(world.get(value.get_slice("=", 0), "")) == value.get_slice("=", 1)
			return world.get(value, false) == true
		"talked_to":
			return world.get("talked_to", []).has(value)
		"visited":
			return world.get("visited_scenes", []).has(value)
		"opened":
			return state.opened_items.get(value, false) == true
		"cutscene":
			return state.cutscenes_viewed.has(value)
		"clue":
			return state.collected_clues.has(value)
		"day":
			return int(state.day) >= int(value)
		"item":
			return int(state.inventory.get(value, 0)) > 0
		"location":
			return state.discovered_locations.has(value)
		"evidence":
			return SaveSystem.evidence_at_least(value, "discovered")
		"examined":
			return SaveSystem.evidence_at_least(value, "examined")
	push_error("[MissionTracker] Unknown condition '%s'." % condition)
	return false


## Fills the counts an objective's description can name: {house_seen} and {house_areas}, the places of the house looked at
## so far and in all (data/home_events.json); {flowers_picked} (of 3) and {sockets_done} (of 3) for A Garden of Our Own;
## {boxes_in} (of 6) for the moving in; {neighbours_met} (of 4) for First Steps; {favours_done} (of 2) and {memories_heard} (of 2) for A Name from the Past;
## {symbols_seen} (of 3) for Signs on the Trail; {plants_found} (of 5) for The Living Garden.
static func _fill(text: String) -> String:
	if not text.contains("{"):
		return text
	var events: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/home_events.json"))
	return text.format({
		"house_seen": SaveSystem.state.world_state.get("house_seen", []).size(),
		"house_areas": events.get("areas", []).size(),
		"boxes_in": SaveSystem.state.world_state.get("boxes_in", []).size(),
		"neighbours_met": load("res://scripts/first_evening.gd").met(),
		"flowers_picked": SaveSystem.state.world_state.get("garden_flowers", []).size(),
		"sockets_done": SaveSystem.state.world_state.get("garden_sockets", []).size(),
		"favours_done": _count_flags(["favour_fav_message_done", "favour_fav_poster_done", "favour_fav_lamp_done"]),
		"memories_heard": _count_flags(["memory_henry_heard", "memory_rose_heard", "memory_townsman_heard"]),
		"symbols_seen": _count_flags(["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen"]),
		"plants_found": _count_items(["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]),
	})


## How many of the world flags are set (the counters of A Name from the Past: favours done, memories heard).
static func _count_flags(flags: Array) -> int:
	var world: Dictionary = SaveSystem.state.world_state
	var count := 0
	for flag in flags:
		if world.get(flag, false) == true:
			count += 1
	return count


## How many of the items are in the inventory (kinds, not how many of each).
static func _count_items(ids: Array) -> int:
	return ids.filter(func(id): return int(SaveSystem.state.inventory.get(id, 0)) > 0).size()


static func _can_complete(id: String) -> bool:
	var mission: Dictionary = GameData.missions[id]
	var conditions: Array = mission.get("completion_conditions", [])
	return not conditions.is_empty() and _all_hold(mission.get("availability_conditions", [])) and _all_hold(conditions)


static func _all_hold(conditions: Array) -> bool:
	for condition in conditions:
		if not condition_met(str(condition)):
			return false
	return true


static func _add_unique(key: String, value: String) -> void:
	var world: Dictionary = SaveSystem.state.world_state
	if not world.has(key):
		world[key] = []
	if not world[key].has(value):
		world[key].append(value)
