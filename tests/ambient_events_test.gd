extends SceneTree
## Checks the optional small events (WP8, ambient_events.gd): each is there only in its part of the story, is reached on foot, happens once where it
## should, survives a save and a load, gives its thing again when a save lacks it, and takes nothing from the quests around it.
## Run: Godot --headless --path . -s res://tests/ambient_events_test.gd

const ALL := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"]
const PATHS := {
	"woodland_W06": "res://scenes/woodland/W06.tscn", "woodland_W13": "res://scenes/woodland/W13.tscn", "woodland_W18": "res://scenes/woodland/W18.tscn",
	"town_square": "res://scenes/TownSquare.tscn", "community_garden": "res://scenes/CommunityGarden.tscn",
	"exterior_home": "res://scenes/ExteriorHome.tscn", "home_floor1": "res://scenes/HomeFloor1.tscn",
}

var failures: Array[String] = []
var save
var Ambient
var scene
var node
var said: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


## A game in which every mission before this one is done.
func _state(mission: String, items := [], flags := []) -> void:
	save.state = save.new_game_state()
	for flag in ["opening_stage", "house_task"]:
		save.state.world_state[flag] = "done"
	for flag in ["box_talk_done", "our_new_home_done", "creek_bridge_fixed", "shed_opened", "mud_event_done"] + flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = ALL.slice(0, ALL.find(mission)) if mission != "" else ALL.duplicate()
	save.state.cutscenes_viewed.append(load("res://scripts/home_pets.gd").CUTSCENE)
	for item in items:
		save.state.inventory[item] = 1
	load("res://scripts/mission_tracker.gd").update()


func _open(id: String, spawn := "") -> void:
	if scene != null:
		scene.queue_free()
		await process_frame
	save.state.pending_spawn = spawn
	scene = load(PATHS[id]).instantiate()
	if "dry_run" in scene:
		scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	node = scene.get_node_or_null("AmbientEvents")
	if node != null:
		node._tick()


func _item(id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("id", "") == id:
			return item
	return {}


func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _has(id: String) -> int:
	return int(save.state.inventory.get(id, 0))


func _walk(target: Vector2) -> void:
	await physics_frame
	scene.click_walker.go_to(target)
	for i in 2400:
		scene._physics_process(1.0 / 60.0)
		if scene.transitioning or scene.scene_dialogue.is_open or not scene.click_walker.is_walking():
			return


func _press() -> void:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	root.push_input(event)
	await process_frame


func _listen() -> void:
	said.clear()
	for i in 80:
		if not scene.scene_dialogue.is_open:
			break
		said.append(scene.scene_dialogue._text_label.text)
		scene.scene_dialogue.advance()
		await process_frame


## Whether the last talk showed Coco close up.
var pet_seen := false


## Walks there, presses E and hears it out. True when that thing was what E was for.
func _use(id: String) -> bool:
	var item := _item(id)
	if item.is_empty():
		return false
	await _walk(item.pos)
	scene._update_nearby()
	if scene.nearby.get("id", "") != id:
		print("    at %s, nearest is %s" % [scene.player.position, scene.nearby.get("id", "")])
		return false
	await _press()
	pet_seen = scene.scene_dialogue.stage.visible and scene.scene_dialogue.stage.pet.visible
	await _listen()
	return true


## A real click on the picture: he walks there, and E follows by itself. Returns how many times it was heard from the start.
func _click(point: Vector2) -> int:
	await _walk(scene.player.position)
	scene.player.position += Vector2(0, 1)
	var target: Dictionary = scene.click_target(point)
	if not target.interact:
		return 0
	await physics_frame
	scene.click_walker.go_to(target.pos, true)
	for i in 2400:
		scene._physics_process(1.0 / 60.0)
		if not scene.click_walker.is_walking():
			break
	for i in 4:
		await process_frame
	var opened := 1 if scene.scene_dialogue.is_open else 0
	await _listen()
	for i in 4:
		await process_frame
	return opened + (1 if scene.scene_dialogue.is_open else 0)


func _reload() -> void:
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()


func _heard(part: String) -> bool:
	return said.any(func(line): return line.contains(part))


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://ambient_events_test.json"
	Ambient = load("res://scripts/ambient_events.gd")

	print("The words")
	var banned: Dictionary = load("res://tests/reveal_rule_test.gd").BANNED
	var text := JSON.stringify(Ambient.all_text())
	for what in banned:
		check(RegEx.create_from_string(banned[what]).search(text) == null, "nothing gives away %s" % what)
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json")).get("items", {})
	if items.is_empty():
		items = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for id in Ambient.GIFTS:
		check(items.has(Ambient.GIFTS[id].item) and ResourceLoader.exists(items[Ambient.GIFTS[id].item].icon), "%s is a real item with a picture" % Ambient.GIFTS[id].item)
	var hint: String = load("res://scripts/puzzle.gd").definition("EV-PZ-003").hints[0]
	check(items.coco_slip.view[0].text == hint, "the slip says what the puzzle's first hint says")

	print("The light on the trail (W06)")
	_state("EV-MQ-006")
	await _open("woodland_W06")
	check(not node.offered("light") and node._drawn == "", "no light before Behind the Vines is done")
	_state("EV-MQ-007")
	await _open("woodland_W06")
	check(node._drawn == "light" and _item("W06_north_trail").get("label") == Ambient.LABEL_LIGHT, "a light, once it is")
	check(await _use("W06_north_trail") and _heard("lantern"), "walked up and looked at it")
	check(_flag("distant_lantern_seen") and node._drawn == "" and _item("W06_north_trail").action == "talk:W06_north_trail", "it goes out, and the trail is itself again")
	_reload()
	await _open("woodland_W06")
	check(node._drawn == "", "it does not come back after a load")
	check(await _use("W06_north_trail") and not _heard("lantern"), "the trail says its own line")

	print("The dry ground under the eaves (W06)")
	check(await _use("ambient_shelter") and _heard("dry"), "walked to it")
	check(await _use("ambient_shelter") and _heard("dry"), "and again")
	check(await _use("W06_door"), "the cabin door is still its own")

	print("Coco in the woods (W06)")
	check(_item("ambient_scent").is_empty() and node._coco == null, "not there while there is nothing to find")
	_state("EV-MQ-009", [], ["woodland_deep_open"])
	await _open("woodland_W06")
	check(node._coco != null, "she is there when the boat has something in it")
	check(await _use("ambient_scent") and _heard("follow us") and _heard("boat") and pet_seen, "she sniffs toward the river, and is seen close up")
	check(await _use("ambient_scent") and not _heard("follow us") and _heard("boat"), "the greeting is said once")
	save.state.world_state["river_tool_taken"] = true
	node._tick()
	check(_item("ambient_scent").is_empty() and node._coco == null, "gone once it is found")
	_state("EV-MQ-010", [], ["woodland_deep_open", "river_tool_taken"])
	await _open("woodland_W06")
	check(await _use("ambient_scent") and _heard("camp"), "in The Living Garden, the camp")
	save.state.inventory["machete"] = 1
	node._tick()
	check(_item("ambient_scent").is_empty(), "gone once the machete is held")

	print("The bottle (W13)")
	_state("EV-MQ-009")
	await _open("woodland_W13")
	check(await _use("ambient_bottle") and _heard("third post"), "walked to it")
	check(await _use("ambient_bottle"), "it can be read again")
	check(await _click(Vector2(884, 602)) == 1 and _heard("third post"), "a click on it reads it, once")
	check(await _use("W13_crate"), "the crate is still its own")
	var held: Dictionary = save.state.inventory.duplicate()
	check(not held.has("bottle_note"), "nothing is taken")

	print("The voice (W18)")
	_state("EV-MQ-009", [], ["woodland_deep_open"])
	await _open("woodland_W18", "from_W16")
	await _walk(Ambient.VOICE_AT)
	node._tick()
	check(not scene.scene_dialogue.is_open, "silent before The Living Garden")
	_state("EV-MQ-010", ["specimen_list"], ["woodland_deep_open"])
	await _open("woodland_W18", "from_W16")
	await _walk(Vector2(1660, 405))
	check(not _flag("ambient_voice_heard") and scene.last_go_to.get("scene", "").ends_with("W19.tscn"), "the way through to W19 does not wake it")
	await _open("woodland_W18", "from_W16")
	await _walk(Ambient.VOICE_AT)
	node._tick()
	await process_frame
	check(scene.scene_dialogue.is_open and _flag("ambient_voice_heard"), "it calls on the path that leads nowhere")
	await _listen()
	var called := _heard("not me")
	var tall := 0.0
	var until := Time.get_ticks_msec() + 20000
	while not scene.scene_dialogue.is_open and Time.get_ticks_msec() < until:
		var spirit = scene.find_child("ForestSpirit", true, false)
		if spirit != null:
			tall = maxf(tall, spirit.modulate.a)
		await process_frame
	check(tall > 0.9 and scene.find_child("ForestSpirit", true, false) == null and scene.camera.follow == scene.player, "something tall stands by the stream for a moment")
	await _listen()
	check(called and _heard("Look at Coco") and not scene.scripted, "and he can go again")
	await _walk(Vector2(745, 100))
	check(scene.player.position.distance_to(Vector2(745, 100)) < 20.0, "back up the path")
	_reload()
	await _open("woodland_W18", "from_W16")
	await _walk(Ambient.VOICE_AT)
	node._tick()
	check(not scene.scene_dialogue.is_open, "once only")

	print("The window nobody remembers (Town square)")
	_state("EV-MQ-004")
	await _open("town_square")
	check(_item("ambient_house").is_empty(), "not before Mist Beyond the Bridge is done")
	_state("EV-MQ-005")
	await _open("town_square")
	check(await _use("ambient_house") and _heard("name"), "walked to it and looked up")
	scene.player.position = Vector2(880, 600)
	check(await _click(Vector2(663, 40)) == 1 and _heard("name"), "a click on the window does the same, once")
	save.state.world_state["evflag_094_new_pact"] = true
	node._tick()
	check(_item("ambient_house").is_empty(), "not on lantern evening")
	_state("", [], ["evflag_094_new_pact", "ending_seen"])
	node._tick()
	check(not _item("ambient_house").is_empty(), "there again after the ending")

	print("The clay token (Community Garden)")
	_state("EV-MQ-003")
	await _open("community_garden")
	check(_item("ambient_token").is_empty(), "not while the garden quest is on")
	_state("EV-MQ-004")
	await _open("community_garden")
	check(await _click(Vector2(612, 200)) == 1 and _has("soil_token") == 1, "found by a click on the bed")
	check(_item("ambient_token").is_empty(), "once only")
	save.state.inventory.erase("soil_token")
	_reload()
	await _open("community_garden")
	check(_has("soil_token") == 1 and _item("ambient_token").is_empty(), "a save without it gets it again")

	print("The kitchen and Coco (home)")
	_state("EV-MQ-003")
	await _open("home_floor1")
	check(scene.settled and _item("ambient_apple").is_empty(), "nothing to take before the garden quest is done")
	_state("EV-MQ-007")
	save.state.completed_missions.append("S05") # her own side quest is over (tests/side_quests_test.gd)
	save.state.world_state["side_begun"] = ["S05"]
	await _open("home_floor1")
	load("res://scripts/puzzle.gd")._record("EV-PZ-003")
	var kept: Dictionary = save.state.world_state.puzzles.duplicate(true)
	for i in 4:
		await _use("coco")
	check(save.state.world_state.coco_cares == ["pet"], "petting her counts once, however often")
	check(await _click(_item("coco").pos + Vector2(0, -12)) == 1, "a click pets her, once")
	check(await _click(Vector2(943, 735)) == 1 and _has("apple") == 1, "an apple from the bowl")
	check(await _use("coco") and _has("apple") == 0 and _heard("bats the apple") and pet_seen, "rolled to her, and she is seen close up")
	check(await _click(Vector2(1155, 655)) == 1 and _has("honey_jar") == 1, "honey from the shelf")
	check(await _use("coco") and _has("honey_jar") == 0 and _heard("sneezes"), "shown to her")
	check(_item("ambient_apple").is_empty() and _item("ambient_honey").is_empty(), "each is there once")
	check(await _use("coco") and _has("coco_slip") == 0, "no slip before What Silas Hid")
	save.state.completed_missions.append("EV-MQ-007")
	load("res://scripts/puzzle.gd")._record("EV-PZ-003").solved = true
	check(node.coco_now() == "pet", "nor once the clock is set")
	load("res://scripts/puzzle.gd")._record("EV-PZ-003").solved = false
	node._tick()
	check(await _use("coco") and _has("coco_slip") == 1 and _heard(hint), "while the clock is to be set, she has the slip")
	check(save.state.world_state.puzzles == kept, "the puzzle's own record is untouched")
	check(await _use("coco") and not _heard(hint), "after that she is petted as ever")
	_reload()
	await _open("home_floor1")
	check(_has("coco_slip") == 1 and _has("apple") == 0 and _has("honey_jar") == 0 and node.cares().size() == 3, "a load changes nothing")
	_state("EV-MQ-004", [], ["kitchen_apple_taken"])
	await _open("home_floor1")
	check(_has("apple") == 1, "an apple that was taken and never given is there again")

	print("The bloom (cottage)")
	_state("EV-MQ-010", ["specimen_list", "plant_hearthroot"])
	await _open("exterior_home")
	check(not _flag("bloom_noticed"), "not without the journal")
	save.state.collected_clues.append("EV-CL-004")
	await _open("exterior_home")
	await process_frame
	check(_flag("bloom_noticed") and scene.scene_dialogue.is_open, "Amelia sees the plant he carries")
	await _listen()
	check(_heard("journal") and not scene.scripted, "and he can go on")
	_reload()
	await _open("exterior_home")
	check(not scene.scene_dialogue.is_open, "once only")
	_state("", ["plant_hearthroot"], ["evflag_094_new_pact", "lantern_evening_done"])
	save.state.collected_clues.append("EV-CL-004")
	await _open("exterior_home")
	check(not _flag("bloom_noticed"), "never over the ending")
	load("res://scripts/ending_sequence.gd").dry_run = true

	print("A walk whose scene goes away")
	_state("EV-MQ-004")
	await _open("exterior_home")
	var host = scene
	var walker := Node2D.new()
	host.add_figure(walker)
	walker.position = host.player.position
	var ended := [false]
	_walk_then(host, walker, ended)
	await process_frame
	check(walker.position != host.player.position, "the walk is on")
	scene = null
	host.free()
	for i in 5:
		await process_frame
	check(not ended[0], "ends quietly, and what waited for it does not go on")

	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _walk_then(host, walker, ended: Array) -> void:
	await load("res://scripts/scene_walkers.gd").walk_together(host, [[walker, Vector2(300, 0)]], 5.0)
	ended[0] = true
