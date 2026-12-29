extends SceneTree
## Checks the pause menu's first page at every objective of the story: the photograph is of the spot that objective is about, its hint
## and its place are shown, and everything fits above the lighthouse drawing without scrolling.
## Run: Godot --headless --path . -s res://tests/objective_page_test.gd

var Facts
var failures := 0
var save


func check(condition: bool, message: String) -> void:
	if not condition or message.begins_with("*"):
		print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


## Makes a step's "until" condition hold.
func _satisfy(condition: String) -> void:
	var kind := condition.get_slice(":", 0)
	var value := condition.substr(kind.length() + 1)
	var state: Dictionary = save.state
	match kind:
		"flag":
			state.world_state[value.get_slice("=", 0)] = value.get_slice("=", 1) if value.contains("=") else true
		"talked_to", "visited":
			var key := "talked_to" if kind == "talked_to" else "visited_scenes"
			state.world_state[key] = state.world_state.get(key, []) + [value]
		"opened":
			state.opened_items[value] = true
		"cutscene":
			state.cutscenes_viewed.append(value)
		"clue":
			state.collected_clues.append(value)
		"item":
			state.inventory[value] = 1
		_:
			check(false, "this test knows the condition %s" % condition)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	Facts = load("res://scripts/ui/pause_menu_facts.gd")
	save.save_path = "user://objective_page_test.json"
	save.state = save.new_game_state()
	var tracker = load("res://scripts/mission_tracker.gd")
	var missions: Dictionary = root.get_node("/root/GameData").missions
	var events = root.get_node("/root/HudEvents")
	var menu = root.get_node("/root/Hud").pause_menu
	var areas: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/home_events.json")).areas
	var seen := {}
	var steps := 0
	for id in tracker.main_mission_ids():
		for condition in missions[id].get("availability_conditions", []):
			if not tracker.condition_met(condition):
				_satisfy(condition)
		for step in missions[id].get("objective_steps", []):
			if str(step.get("title", "")) != "":
				steps += 1
				var name := "%s, %s" % [id, step.title]
				check(tracker.current_step() == step, "%s: is the objective now (%s)" % [name, tracker.current_step().get("title", "")])
				tracker.show_objective()
				var in_house: bool = save.state.world_state.get("house_task", "") != "done"
				events.places_changed.emit(areas.map(func(area): return {"label": area.label, "seen": area.id == "kitchen"}))
				menu.open()
				for i in 6:
					await process_frame
				var path: String = Facts.OBJECTIVE_PICTURE % str(step.get("picture", "?"))
				check(ResourceLoader.exists(path) and Facts.picture_of_objective(step.title, "", save.state)[0] == path, name + ": has its own photograph")
				var art: TextureRect = menu._right.find_child("photo_front", true, false).find_children("*", "TextureRect", true, false)[0]
				check(art.texture != null and art.texture.get_width() == 640, name + ": which is shown")
				seen[path] = true
				check((menu._right.find_child("places", true, false) != null) == in_house, name + ": the list of the house only while looking around it")
				var hint: Label = menu._right.find_child("objective_hint", true, false)
				check(in_house or hint != null and hint.text.length() > 10 and not hint.text.contains("{"), name + ": says what to do")
				var stop: Label = menu._right.find_child("next_stop", true, false)
				check((stop != null) == (step.has("destination") or step.has("destinations")), name + ": and where")
				var scroll: ScrollContainer = menu._right.find_child("scroll", true, false)
				check(scroll.get_child(0).get_combined_minimum_size().y <= scroll.size.y, "%s: fits (%d of %d)" % [name, scroll.get_child(0).get_combined_minimum_size().y, scroll.size.y])
				menu.close()
			_satisfy(str(step.until))
		if not save.state.completed_missions.has(id):
			save.state.completed_missions.append(id)
	check(steps > 40, "* %d objectives looked at, %d photographs" % [steps, seen.size()])

	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	save.state.world_state["house_task"] = "done"
	tracker.show_objective()
	check(not Facts.at_next_stop("town_square") and Facts.at_next_stop("exterior_home"), "* the page knows when he is already there")
	check(Facts.without_counter("0 of 3 kinds picked. Look.") == "Look." and Facts.without_counter("(0 of 5) They grow.") == "They grow." and Facts.without_counter("Two.") == "Two.", "* the count is not said twice")
	print("CHECK(S) FAILED: %d" % failures if failures > 0 else "All objective page checks passed.")
	quit(1 if failures > 0 else 0)
