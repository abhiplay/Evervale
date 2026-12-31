extends SceneTree
## Plays Charlie's Discovery (side quest S04): it begins by petting Charlie in the settled house once A Day in Town is done, he walks with
## Oliver outdoors, leads the way on the beach and digs up the toy boat; the story's own objective never changes; a walk left halfway goes
## on where it was; the missions page and the map show it; Walter knows the boat.
## Run: Godot --headless --path . -s res://tests/charlie_quest_test.gd

const MAX_FRAMES := 1500
const ID := "S04"

var failures: Array[String] = []
var save
var hud
var events
var tracker
var notices: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	hud = root.get_node("/root/Hud")
	events = root.get_node("/root/HudEvents")
	tracker = load("res://scripts/mission_tracker.gd")
	var Quest = load("res://scripts/charlie_quest.gd")
	var Access = load("res://scripts/map_access.gd")
	var Facts = load("res://scripts/ui/pause_menu_facts.gd")
	save.save_path = "user://charlie_quest_test.json"
	events.notification_requested.connect(func(text): notices.append(text))

	print("Before A Day in Town is done")
	_state(["M01", "M02"])
	var house = await _open("HomeFloor1")
	check(not tracker.can_begin_side(ID) and not house.interactables.any(func(i): return str(i.get("action", "")) == "charlie:start"), "petting him is only petting")
	check(not tracker.begin_side(ID) and tracker.active_side().is_empty(), "the walk cannot begin")
	await _close(house)

	print("At home")
	_state(["M01", "M02", "M03"])
	house = await _open("HomeFloor1")
	var story := str(tracker.current_step().title)
	var charlie: Dictionary = house.interactables.filter(func(i): return i.id == "charlie")[0]
	house.player.position = charlie.pos + Vector2(0, 30)
	await _frames(3)
	check(house.nearby.get("id", "") == "charlie", "he is there to pet")
	await _press_e()
	check(house.scene_dialogue.is_open and not house.scene_dialogue.small, "E pets him, seen close up")
	await _read(house)
	check(tracker.active_side() == [ID], "the walk is on")
	check(notices.has("Side quest: Charlie's Discovery"), "and is announced")
	check(str(tracker.current_step().title) == story and save.state.active_missions == ["EV-MQ-002"], "the story's objective is as it was (%s)" % story)
	check(Access.marked_places() == ["home", "beach"], "the map marks the beach as well (%s)" % str(Access.marked_places()))
	check(Facts.side_progress()[0].step == "Take Charlie to the beach", "the missions page names the step")
	var quest = house.get_node("CharlieQuest")
	var before: Vector2 = quest.dog.position
	house.player.position += Vector2(0, 60)
	for i in 60:
		house.move_player(Vector2.DOWN, 0.0)
		await physics_frame
	check(quest.dog.position.distance_to(before) > 20.0, "he gets up and comes along")
	await _close(house)

	print("Outdoors")
	for place in ["ExteriorHome", "TownSquare", "LakeSW"]:
		var scene = await _open(place)
		var q = scene.get_node("CharlieQuest")
		check(q.dog != null and q.dog.position.distance_to(scene.player.position) < 60.0, "%s: he is beside Oliver" % place)
		await _close(scene)
	var garden = await _open("CommunityGarden")
	var other = garden.get_node("CharlieQuest").act("tray:look")
	check(other is String and other == "", "he leaves the other quests' actions to them")
	await _close(garden)
	house = await _open("HomeFloor1")
	check(house.interactables.any(func(i): return i.id == "charlie" and "front door" in str(i.lines) and not i.has("action")), "back in the house he asks to go out again")
	await _close(house)

	print("On the beach")
	var beach = await _open("Beach")
	quest = beach.get_node("CharlieQuest")
	for spot in Quest.SPOTS:
		check(beach.click_walker.fits(spot.at + Quest.BESIDE), "Oliver can stand by %s" % str(spot.at))
	await _until(func(): return beach.scene_dialogue.is_open)
	check(beach.scene_dialogue.small, "Oliver's words are a small caption")
	await _read(beach)
	check(Facts.side_progress()[0].step == "Follow Charlie's nose", "the step has moved on")
	for n in 2:
		await _look(beach, quest, n)
	check(quest.looked_at() == 2, "two places looked at")
	await _until(func(): return quest.waiting == 2)
	await _close(beach)

	print("Left halfway, and back")
	beach = await _open("Beach")
	quest = beach.get_node("CharlieQuest")
	check(await _until(func(): return quest.waiting == 2), "he leads on to the third place")
	check(quest._prints.size() > 20, "his prints show the way so far")
	await _look(beach, quest, 2)
	await _until(func(): return quest.waiting == 3)
	beach.player.position = Quest.SPOTS[3].at + Vector2(4, 14)
	quest.act("charlie:look")
	check(await _until(func(): return hud.viewer.visible or _advance(beach)), "he digs, and the boat is shown up close")
	check(save.state.inventory.get("toy_boat", 0) == 1 and save.state.world_state.get("charlie_boat_found", false), "the boat is kept")
	check(beach.player.position.distance_to(Quest.SPOTS[3].at) > 38.0, "Oliver has stepped back from the hole")
	hud.viewer.close()
	await _read(beach)
	check(save.state.completed_missions.has(ID) and tracker.active_side().is_empty(), "the side quest is complete")
	check(notices.has("Completed: Charlie's Discovery") and notices.has("Added: Toy boat"), "and says so")
	check(int(save.state.character_trust.get("charlie", 0)) == Quest.BOND, "Charlie is a better friend")
	check(str(tracker.current_step().title) == story, "the story's objective is still as it was")
	check(Facts.completed_side(save.state) == [ID] and Facts.side_progress().is_empty(), "the missions page lists it as done")
	await _frames(30)
	check(quest.dog.animation == "sit" and not beach.scripted, "he sits, pleased with himself")
	await _close(beach)

	print("Afterwards")
	save.state.inventory.erase("toy_boat")
	beach = await _open("Beach")
	check(save.state.inventory.get("toy_boat", 0) == 1, "a save without the boat gets it again")
	check(beach.get_node("CharlieQuest").dog == null and not beach.interactables.any(func(i): return i.id == "charlie_spot"), "nothing more to follow on the beach")
	await _close(beach)
	house = await _open("HomeFloor1")
	check(house.interactables.any(func(i): return i.id == "charlie" and not i.has("action")), "he is home again, to be petted as before")
	await _close(house)
	var lake = await _open("LakeSW")
	save.state.world_state["walter_met"] = true
	lake.player.position = Vector2(740, 520)
	await _frames(3)
	lake._do_action("talk_walter")
	await _until(func(): return lake.scene_dialogue.is_open)
	check("dug it up on the beach" in lake.scene_dialogue._text_label.text, "Oliver shows Walter the boat")
	await _read(lake)
	lake._do_action("talk_walter")
	await _until(func(): return lake.scene_dialogue.is_open)
	check(not "dug it up" in lake.scene_dialogue._text_label.text, "once")
	await _read(lake)
	await _close(lake)

	print("RESULT: %s" % ("PASS" if failures.is_empty() else "FAIL %d: %s" % [failures.size(), str(failures)]))
	quit(0 if failures.is_empty() else 1)


func _state(done: Array) -> void:
	save.state = save.new_game_state()
	save.state.completed_missions = done.duplicate()
	save.state.cutscenes_viewed = ["CS-003"]
	for flag in ["opening_stage", "house_task"]:
		save.state.world_state[flag] = "done"
	save.state.world_state["our_new_home_done"] = true


## Oliver walks to where Charlie waits, by a click, and looks.
func _look(beach, quest, n: int) -> void:
	check(await _until(func(): return quest.waiting == n), "he stops at place %d" % (n + 1))
	check(quest.dog.animation == "sniff" and quest.dog.position.distance_to(quest._stand_at(n)) < 2.0, "with his nose down")
	beach.click_walker.go_to(quest.SPOTS[n].at + quest.BESIDE, true)
	check(await _until(func(): return beach.scene_dialogue.is_open), "Oliver walks up and looks")
	check(beach.scene_dialogue.small, "a small caption")
	await _read(beach)


func _advance(scene) -> bool:
	if scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()
	return false


## Reads everything until it is quiet.
func _read(scene) -> void:
	var quiet := 0
	for i in MAX_FRAMES:
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
			quiet = 0
		elif not scene.scripted:
			quiet += 1
			if quiet > 4:
				return
		await physics_frame
	check(false, "the talk ends")


func _press_e() -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await _frames(2)


func _until(condition: Callable) -> bool:
	for i in MAX_FRAMES:
		if condition.call():
			return true
		await physics_frame
	return false


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _open(scene_name: String):
	var scene = load("res://scenes/%s.tscn" % scene_name).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(4)
	return scene


func _close(scene) -> void:
	current_scene = null
	scene.free()
	await process_frame
