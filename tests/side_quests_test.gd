extends SceneTree
## Plays the small side quests from beginning to end (scripts/side_quests.gd, data/side_quests.json) the way a player does: walk to the
## place or person, press E, read. Checks that every step can be walked to, that the page names a step until the end, that nothing is
## given twice, that the story's own objective stays as it is, and that a quest left halfway goes on where it was.
## Run: Godot --headless --path . -s res://tests/side_quests_test.gd      (one quest only: add -- S01)

var Quests # loaded once the autoloads are there
var Puzzles
const SCENES := {"town_hall": "TownHall", "emporium": "Emporium", "cafe": "Cafe", "farm": "Farm", "riverbank": "Riverbank", "neighbourhood": "Neighbourhood", "town_square": "TownSquare", "lake_sw": "LakeSW", "lake": "Lake",
	"beach": "Beach", "viewpoint": "Viewpoint", "college": "College", "home_floor1": "HomeFloor1", "bedroom_upstairs": "BedroomUpstairs", "exterior_home": "ExteriorHome",
	"old_mill": "OldMill", "school_garden": "SchoolGarden", "mountain_trail": "MountainTrail", "campground": "Campground", "lake_nw": "LakeNW", "lake_se": "LakeSE"}
const DONE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004"]
## What else is over before these can begin.
const LATER := {"S12": ["EV-MQ-005", "EV-MQ-006"], "S13": ["EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"]}
const REWARDS := {"S01": "recipe_card", "S02": "sweet_peas", "S03": "postcard_album", "S05": "", "S06": "old_photograph", "S08": "sweets", "S09": "mill_loaf", "S10": "nora_notes", "S11": "brass_lamp", "S12": "star_drawing", "S13": "paper_lantern"}

var failures: Array[String] = []
var save
var events
var tracker


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(done: Array) -> void:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true, "talked_to": ["coco", "charlie"], "coco_cares": ["pet"]}, true)
	# Everybody has been met and has said what the story gives them to say.
	for flag in ["cafe_welcome_done", "met_samuel_carter", "met_nora_ellis", "met_eleanor_finch", "met_george_miller", "walter_met", "elder_spoken", "memory_henry_heard", "fav_message_given", "favour_fav_message_done",
			"memory_rose_heard", "fav_poster_given", "favour_fav_poster_done", "met_rose_west", "rose_met", "memory_townsman_heard"]:
		save.state.world_state[flag] = true
	save.state.cutscenes_viewed = ["CS-001", "CS-002", "CS-003"]
	save.state.completed_missions = done.duplicate()


func _open(id: String) -> Node:
	save.state.pending_spawn = ""
	var scene: Node = load("res://scenes/%s.tscn" % SCENES[id]).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 6:
		await physics_frame
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _press() -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


## Goes to the step's place and does it. False when it is not offered.
func _do(scene: Node, step: Dictionary) -> bool:
	var quests = scene.get_node("SideQuests")
	quests.refresh()
	var found := {}
	for item in scene.interactables:
		if item.get("side", "") == step.id:
			found = item
	if found.is_empty():
		return false
	for item in step.get("take", []):
		if int(save.state.inventory.get(item, 0)) < 1:
			check(false, "%s is in the bag before %s takes it" % [item, step.id])
	# Somewhere within reach of it that he can walk to.
	var stand := Vector2.INF
	for reach in [8.0, 24.0, 40.0, 56.0, scene.INTERACT_RADIUS - 5.0]: # the last: across a counter
		for turn in 12:
			var spot: Vector2 = found.pos + Vector2.from_angle(TAU * turn / 12.0) * reach
			var goals: Array[Vector2] = [spot]
			if stand == Vector2.INF and scene.click_walker.fits(spot) and not scene.click_walker.route(scene.player.position, goals).is_empty():
				stand = spot
	if stand == Vector2.INF:
		check(false, "%s can be walked to" % step.id)
		stand = found.pos
	scene.player.position = stand
	for i in 3:
		await physics_frame
	if scene.nearby.get("side", "") != step.id:
		check(false, "%s is what E uses there (it is %s)" % [step.id, scene.nearby.get("id", "nothing")])
	await _press()
	var frames := 0
	while (quests._busy or scene.scene_dialogue.is_open) and frames < 1500:
		var stars := scene.get_node("SideQuests").get_children().filter(func(n): return n.has_method("join"))
		if not stars.is_empty():
			_join_stars(stars[0])
		elif step.has("puzzle") and events.screen_open and not Puzzles.solved(step.puzzle):
			await _solve(step.puzzle)
		elif events.screen_open:
			root.get_node("/root/Hud").find_children("*", "ItemViewer", true, false).map(func(v): v.close())
		elif scene.scene_dialogue.is_open and frames % 3 == 0:
			await _press()
		await process_frame
		frames += 1
	if frames >= 1500:
		check(false, "%s comes to an end" % step.id)
	if save.state.world_state.get(step.flag, false) != true:
		check(false, "pressing E does %s" % step.id)
	if step.has("change_sound"):
		check(root.get_node("/root/SceneSounds").last == step.change_sound, "%s is heard with its line (%s)" % [step.id, step.change_sound])
	return true


## Tries the pieces in the order they lie in, which is wrong, then in the right one, and closes the lock.
func _solve(id: String) -> void:
	var def: Dictionary = Puzzles.definition(id)
	check(def.answer != def.symbols and not Puzzles.attempt(id, def.symbols).ok, "%s: the order they lie in does not open it" % id)
	check(def.pictures.size() == def.answer.size() and def.pictures.values().all(func(p): return ResourceLoader.exists(p)), "%s: every piece has its picture" % id)
	check(Puzzles.attempt(id, def.answer).ok, "%s: the right order does" % id)
	for lock in root.find_children("*", "", true, false):
		if lock.get_script() != null and lock.get_script().resource_path == "res://scripts/ui/symbol_puzzle.gd":
			lock.hide_puzzle()
	await process_frame


func _join_stars(sky: Node) -> void:
	var joined := 0
	while sky.next_star() != null and joined < 100:
		sky.join()
		joined += 1
	check(joined == sky.SHAPES.reduce(func(sum, shape): return sum + shape.stars.size(), 0), "%d stars are joined" % joined)
	sky._leave(true)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	tracker = load("res://scripts/mission_tracker.gd")
	var Facts = load("res://scripts/ui/pause_menu_facts.gd")
	var Access = load("res://scripts/map_access.gd")
	save.save_path = "user://side_quests_test.json"
	Quests = load("res://scripts/side_quests.gd")
	Puzzles = load("res://scripts/puzzle.gd")
	var data: Dictionary = Quests.data()

	print("The data")
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	var ids := {}
	for step in data.steps:
		check(not ids.has(step.id), "%s is there once" % step.id) if ids.has(step.id) else null
		ids[step.id] = true
		for item in step.get("give", []) + step.get("take", []):
			if not items.has(item):
				check(false, "%s: %s is an item" % [step.id, item])
	for prop in data.props:
		if prop.has("image") and not ResourceLoader.exists(prop.image):
			check(false, "the picture of %s is there" % prop.id)
	check(ids.size() == data.steps.size(), "%d steps" % ids.size())

	print("Too early")
	_state(["M01", "M02"])
	for id in REWARDS:
		check(not tracker.can_begin_side(id), "%s cannot begin yet" % id)

	var only := OS.get_cmdline_user_args()
	for id in REWARDS:
		if not only.is_empty() and not only.has(id):
			continue
		print("%s %s" % [id, root.get_node("/root/GameData").missions[id].title])
		_state(DONE + LATER.get(id, []))
		if id == "S13":
			save.state.world_state.merge({"evflag_094_new_pact": true, "lantern_evening_done": true, "ending_seen": true, "elder_cabin_told": true, "cabin_lead_known": true}, true)
			for who in ["henry", "rose", "elder", "townsman", "samuel", "eleanor", "george", "walter"]:
				save.state.world_state["festival_%s_heard" % who] = true # what the story gives them to say after it
				save.state.world_state["remembers_%s_heard" % who] = true
		# The others are over: somebody who asks for two things asks for one at a time.
		save.state.completed_missions.append_array(REWARDS.keys().filter(func(other): return other != id))
		save.state.world_state["side_begun"] = REWARDS.keys().filter(func(other): return other != id)
		if id == "S13": # what Walter asks for first, by his bench
			save.state.completed_missions.append("S07")
			save.state.world_state.side_begun.append("S07")
		var story := str(tracker.current_step().get("title", ""))
		var todo: Array = data.steps.filter(func(step): return step.quest == id)
		var total := todo.size()
		var places: Array = []
		var rounds := 0
		while not todo.is_empty() and rounds < 20:
			rounds += 1
			var before := todo.size()
			for place in SCENES:
				if not todo.any(func(step): return step.scene == place and Quests.is_open(step)):
					continue
				var scene = await _open(place)
				var again := true
				while again:
					again = false
					for step in todo.duplicate():
						if step.scene != place or not Quests.is_open(step):
							continue
						if await _do(scene, step):
							todo.erase(step)
							again = true
							if not step.get("begin", false) and not todo.is_empty() and str(tracker.side_step(id).get("title", "")) == "":
								check(false, "after %s the page names what to do" % step.id)
							for mark in Access.marked_places():
								if not places.has(mark):
									places.append(mark)
				_close(scene)
			if todo.size() == before:
				save.state.day = int(save.state.day) + 1 # a night's sleep
				if rounds > 14:
					break
		check(todo.is_empty(), "all %d steps are done%s" % [total, "" if todo.is_empty() else ", but not " + str(todo.map(func(s): return s.id))])
		check(save.state.completed_missions.has(id) and tracker.active_side().is_empty(), "the quest is complete")
		check(REWARDS[id] == "" or int(save.state.inventory.get(REWARDS[id], 0)) == 1, "its keepsake is in the bag, once")
		var left: Array = save.state.inventory.keys().filter(func(item): return data.steps.any(func(step): return step.quest == id and item in step.get("take", [])))
		check(left.is_empty(), "nothing is left over %s" % str(left if not left.is_empty() else ""))
		check(str(tracker.current_step().get("title", "")) == story, "the story's objective is as it was")
		check(places.size() > (0 if id == "S08" else 1), "the map showed the way (%s)" % ", ".join(places))

	print("One ladder, as the square and the board show it")
	_state(["M01", "M02"])
	var square = await _open("town_square")
	check(square.find_child("Side_ladder", true, false) == null, "no ladder before the town has been met")
	_close(square)
	_state(DONE)
	square = await _open("town_square")
	check(square.find_child("Side_ladder", true, false) != null, "it leans between the shops")
	check(not square.interactables.any(func(i): return i.get("side", "") == "ladder_take"), "and cannot be taken without asking")
	_close(square)
	var words := {}
	for stage in ["before", "on", "same day", "next day"]:
		if stage == "on":
			save.state.world_state.merge({"side_begun": ["S08"], "ladder_begun": true}, true)
		elif stage == "same day":
			save.state.world_state.merge({"ladder_george": true, "ladder_told": true, "ladder_taken": true, "ladder_back": true, "ladder_done": true, "ladder_day": int(save.state.day)}, true)
			save.state.completed_missions.append("S08")
		elif stage == "next day":
			save.state.day = int(save.state.day) + 1
		var hall = await _open("town_hall")
		words[stage] = str(hall.interactables.filter(func(i): return i.id == "noticeboard")[0].lines[0])
		_close(hall)
		if stage in ["same day", "next day"]:
			square = await _open("town_square")
			check((square.find_child("Side_ladder_lent", true, false) != null) == (stage == "same day"), "the ladder on the %s" % stage)
			_close(square)
	check(words.values().size() == 4 and words["same day"].begins_with("Both notes are gone") and words["next day"].begins_with("Lost: one ladder. G."), "the board has other words each time")
	var seen := {}
	for text in words.values():
		seen[text] = true
	check(seen.size() == 4, "four different ones")

	print("Left halfway")
	_state(DONE)
	var cafe = await _open("cafe")
	await _do(cafe, data.steps.filter(func(s): return s.id == "recipe_begin")[0])
	_close(cafe)
	check(int(save.state.inventory.get("recipe_half", 0)) == 1, "half a card in the bag")
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	check(tracker.active_side() == ["S01"] and Facts.side_progress()[0].step == "Ask Eleanor about the card", "after loading it goes on where it was")
	cafe = await _open("cafe")
	check(not cafe.interactables.any(func(i): return i.has("side")), "and Henry does not ask again")
	_close(cafe)

	print("The story first")
	_state(DONE)
	save.state.world_state.erase("cafe_welcome_done")
	save.state.world_state.erase("memory_henry_heard")
	cafe = await _open("cafe")
	check(not cafe.interactables.any(func(i): return i.has("side")), "Henry says what the story gives him before he asks for help")
	_close(cafe)

	print("What stays")
	_state(DONE)
	save.state.world_state.merge({"coco_nap_bedroom": true, "coco_nap_garden": true, "coco_nap_corner": true, "coco_corner_done": true, "plot_weeds_left": true, "plot_weeds_right": true, "plot_sown": true, "plot_watered": true, "plot_watered_day": 1, "plot_seen": true}, true)
	save.state.day = 5
	save.state.completed_missions.append_array(["S02", "S05"])
	var house = await _open("home_floor1")
	check(house.find_child("Side_corner_cushion", true, false) != null, "Coco's cushion stays in her corner")
	check(house.find_child("Pet_coco", true, false).position.distance_to(Vector2(data.coco_corner[0], data.coco_corner[1])) < 1.0, "and she is on it")
	_close(house)
	var lane = await _open("neighbourhood")
	check(lane.find_child("Side_bloom_left_a", true, false) != null and lane.find_child("Side_sprouts_left", true, false) == null, "the garden stays in bloom")
	_close(lane)
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
