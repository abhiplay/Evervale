extends SceneTree
## Plays the second half of the game on one save, from the end of A Name from the Past to the credits and the open cave (docs/FULL_GAME_BUILD_PLAN.md
## section 12). Oliver walks with click-to-walk through the real scenes and leaves by their exits, with a save and a load at every one.
## Act I up to there has its own flow tests; its state comes from tools/act1_end_save.gd. Not played here: the town map between
## the woods, the square, the garden and home, and the real change of scene (the scenes only note where he would go).
## Run: Godot --headless --path . -s res://tests/whole_game_test.gd

const CABIN := "res://scenes/HaleCabinInterior.tscn"
const MAP := "res://scenes/WorldMap.tscn"
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]
const CONNECTED := ["EV-PH-05", "EV-CL-002", "EV-CL-007", "EV-PH-04", "EV-CL-005", "EV-CL-006", "EV-CL-008"]
const CHAPTERS := {"EV-MQ-006": 2, "EV-MQ-007": 2, "EV-MQ-008": 3, "EV-MQ-009": 4, "EV-MQ-010": 5, "EV-MQ-011": 6}

var failures: Array[String] = []
var save
var tracker
var P
var Woodland
var hud
var scene
var said: Array[String] = []
var notes: Array[String] = []
## Every main mission that was on, with the chapter the game was in then.
var chapters := {}


## The first failure ends the test: whatever came after it would only be its consequence.
func check(condition: bool, message: String) -> void:
	if not failures.is_empty():
		return
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)
		if scene != null:
			print("       in %s at %s, near '%s', talking %s, scripted %s, objective '%s'" % [scene.SCENE_ID, scene.player.position,
					scene.nearby.get("id", ""), scene.scene_dialogue.is_open, scene.scripted, _step()])
		print("\n1 CHECK(S) FAILED")
		quit(1)


# ---------------------------------------------------------------- playing

func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


func _done(mission: String) -> bool:
	return save.state.completed_missions.back() == mission and save.state.completed_missions.count(mission) == 1


func _node(script: String):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/%s.gd" % script:
			return child
	return null


func _item(id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("id", "") == id:
			return item
	return {}


func _enter(path: String, spawn := "") -> void:
	if scene != null:
		scene.queue_free()
		await process_frame
	save.state.pending_spawn = spawn
	scene = load(path).instantiate()
	if "dry_run" in scene:
		scene.dry_run = true
	root.add_child(scene)
	for i in 3:
		await process_frame
		await physics_frame
	_watch()


func _watch() -> void:
	var on: String = tracker.active_mission()
	if on != "" and not chapters.has(on):
		chapters[on] = int(save.state.current_chapter)


func _reload() -> void:
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()


## Time passes until he stops, leaves, or somebody speaks.
func _walk(target: Vector2) -> void:
	await physics_frame  # move_and_slide() takes full steps only inside a physics frame
	scene.click_walker.go_to(target)
	for i in 2400:
		scene._physics_process(1.0 / 60.0)
		for child in scene.get_children():
			if child.has_method("act") and child.has_method("_physics_process"):
				child._physics_process(1.0 / 60.0)
		if scene.transitioning or scene.scene_dialogue.is_open or not scene.click_walker.is_walking():
			return


## Reads what is said to its end, and what follows it.
func _listen() -> void:
	var quiet := 0
	var until := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < until:
		if scene.scene_dialogue.is_open:
			quiet = 0
			said.append(scene.scene_dialogue._text_label.text)
			scene.scene_dialogue.advance()
		else:
			quiet += 1
			if quiet > 4 and not scene.scripted:
				break
		await process_frame
	_watch()


## Walks to a thing (again, if somebody speaks on the way) and presses E.
func _use(id: String) -> void:
	for i in 3:
		if _item(id).is_empty():
			break
		await _walk(_item(id).pos)
		if not scene.scene_dialogue.is_open and not scene.scripted:
			break
		await _listen()
	scene._update_nearby()
	var at: bool = scene.nearby.get("id", "") == id
	check(at, "%s: walked to %s" % [scene.SCENE_ID, id])
	if at:
		await process_frame
		if scene.scene_dialogue.is_open or scene.scripted:
			await _listen()  # somebody spoke just before he pressed E, which would only have turned the page
		for pressed in [true, false]:
			var key := InputEventAction.new()
			key.action = "interact"
			key.pressed = pressed
			root.push_input(key)
		await _listen()


## The puzzle that is open is solved on its screen, tile by tile.
func _solve(puzzle: String) -> void:
	var screen = hud.puzzle_screen
	check(screen.visible and screen.puzzle_id == puzzle, "%s opens" % puzzle)
	for tile in P.definition(puzzle).answer:
		screen._choose(tile)
	screen._on_try()
	check(P.solved(puzzle), "%s is solved" % puzzle)
	if screen.visible:
		screen.hide_puzzle()
	for i in 12:
		await physics_frame
	await _listen()


## Leaves by the exit to a scene, and arrives there after a save and a load. False when he could not.
func _go(path: String) -> bool:
	var rects: Array = scene.EXITS.filter(func(exit): return exit.scene == path).map(func(exit): return exit.rect)
	if path == MAP:
		rects = [scene.GATE_RECT]
	for rect in rects:
		for i in 3:
			await _walk(rect.get_center())
			if not scene.scene_dialogue.is_open:
				break
			await _listen()
	var to: Dictionary = scene.last_go_to
	if to.get("scene", "") != path:
		check(false, "walked from %s to %s" % [scene.SCENE_ID, path.get_file()])
		return false
	_reload()
	if path != MAP:
		await _enter(to.scene, to.spawn)
	return true


## The shortest way through the woods as they are open now, [] when there is none.
func _way(from: String, to: String) -> Array:
	var ways := [[from]]
	var seen := [from]
	while not ways.is_empty():
		var way: Array = ways.pop_front()
		if way[-1] == to:
			return way
		var next: Array = Woodland.ADJACENCY[way[-1]].duplicate()
		for pair in Woodland.SHORTCUTS:
			if way[-1] in pair:
				next.append(pair[1 - pair.find(way[-1])])
		for id in next:
			if id != "village" and not id in seen and Woodland.is_open(Woodland.route_flag(way[-1], id)):
				seen.append(id)
				ways.append(way + [id])
	return []


func _travel(to: String) -> void:
	var way := _way(scene.woodland_id, to)
	check(way.size() > 0, "there is a way from %s to %s" % [scene.woodland_id, to])
	for id in way.slice(1):
		if not await _go(Woodland.scene_path(id)):
			return
	check(scene.woodland_id == to, "on foot: %s" % " ".join(way))


func _to_the_village() -> void:
	await _travel("W01")
	check(await _go(MAP), "out of the woods to the town map")


## Which of these cannot be walked to from the edge of the woods now.
func _shut(ids: Array) -> Array:
	return ids.filter(func(id): return _way("W01", id).is_empty())


## Between two phases: a save, a load and the same place again. Nothing is given twice, and the story stands where it stood.
func _boundary(what: String, mission: String, path: String, spawn := "") -> void:
	var before := [save.state.inventory.duplicate(), save.state.collected_clues.duplicate(), save.state.completed_missions.duplicate(), save.state.character_trust.duplicate()]
	var heard := notes.size()
	for i in 2:
		_reload()
		await _enter(path, spawn)
		for j in 20:
			await physics_frame
		await _listen()
	var after := [save.state.inventory, save.state.collected_clues, save.state.completed_missions, save.state.character_trust]
	check(_same(before, after), "%s: loaded and entered twice, nothing is given again" % what)
	check(notes.size() == heard, "%s: and nothing is announced again %s" % [what, str(notes.slice(heard))])
	check(tracker.active_mission() == mission, "%s: %s is on" % [what, mission if mission != "" else "nothing"])


func _same(a: Array, b: Array) -> bool:
	for i in a.size():
		if JSON.stringify(a[i], "", true).replace(".0", "") != JSON.stringify(b[i], "", true).replace(".0", ""):
			print("       ", a[i], " / ", b[i])
			return false
	return true


## Back to the village and up to the College, for a talk with the professor; then from the edge of the woods again.
func _to_the_professor(answer := "") -> void:
	await _to_the_village()
	await _enter("res://scenes/College.tscn", "from_map")
	await _use("silas_wren")
	if answer != "":
		for i in 200:
			if scene.scene_dialogue.get_parent().has_node("ChoiceBox"):
				break
			await process_frame
		var box = scene.scene_dialogue.get_parent().get_node_or_null("ChoiceBox")
		check(box != null, "he asks for the notebook")
		if box != null:
			box.choose(answer)
		await _listen()
	_reload()
	await _enter(Woodland.scene_path("W01"), "from_village")


# ---------------------------------------------------------------- the story

func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	Woodland = load("res://scripts/woodland.gd")
	hud = root.get_node("/root/Hud")
	save.save_path = "user://whole_game_test.json"
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))
	var ending = load("res://scripts/ending_sequence.gd")
	ending.dry_run = true
	var act1 = load("res://tools/act1_end_save.gd")

	print("P3 Signs on the Trail")
	save.state = act1.before_trail(save.new_game_state())
	tracker.update()
	check(tracker.active_mission() == "EV-MQ-005", "Act I has come to the trail")
	await _enter(Woodland.scene_path("W01"), "from_village")
	await _travel("W03")
	await _use("W03_trail_leaf")
	await _travel("W04")
	await _use("W04_trail_fence")
	await _travel("W03")
	await _use("W03_old_saw")
	await _travel("W04")
	await _use("unlock_W04_W02_trunk")
	for i in 400:
		if _flag("woodland_west_open") and not scene.scripted:
			break
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await create_timer(0.03).timeout
	await _travel("W05")
	await _use("W05_trail_lens")
	await _use("W05_trail_cache") # the leaves
	await _use("W05_trail_cache")
	await _solve("EV-PZ-001")
	await _use("W05_trail_cache")
	check(_done("EV-MQ-005"), "EV-MQ-005 is complete")
	var end: Dictionary = act1.at_end(save.new_game_state())
	check(_same([end.inventory, end.collected_clues, end.completed_missions, end.character_trust], [save.state.inventory, save.state.collected_clues, save.state.completed_missions, save.state.character_trust]), "the playtest save holds what playing gives")
	check(end.world_state.keys().filter(func(key): return end.world_state[key] is bool and not _flag(key)).is_empty(), "and only flags that playing sets")
	await _boundary("P3 to P4", "EV-MQ-006", Woodland.scene_path("W05"), "from_W04")

	print("P4 The Hale cabin")
	check(_shut(["W06"]).is_empty() and _shut(["W12"]) == ["W12"], "the cabin can be reached, the old bridge cannot")
	await _travel("W06")
	await _use("W06_door")
	await _use("W06_door")
	check(scene.last_go_to.get("scene", "") == CABIN, "the key opens the door")
	_reload()
	await _enter(CABIN, "from_W06")
	for id in ["cabin_table", "cabin_mantel", "cabin_clock", "cabin_chest"]:
		await _use(id)
	if not _done("EV-MQ-006"):
		await _walk(scene.WINDOW_TRIGGER)
		await _listen()
	check(_done("EV-MQ-006"), "EV-MQ-006 is complete")
	await _use("cabin_mantel")
	await _solve("EV-PZ-002")
	check(int(save.state.inventory.get("cabinet_key", 0)) == 1, "the cabinet key")
	await _use("cabin_chest")
	check(_done("EV-MQ-007"), "EV-MQ-007 is complete")
	await _use("cabin_table")
	for i in 12:
		if hud.viewer.visible:
			hud.viewer.close()
		await process_frame
	await _listen()
	await _use("cabin_clock")
	await _solve("EV-PZ-003")
	await _use("cabin_clock")
	check(not _done("EV-MQ-008"), "the professor is still to be asked")
	await _go(Woodland.scene_path("W06"))
	await _to_the_professor("hidden")
	check(_done("EV-MQ-008") and save.state.story_choices.get("silas_notebook", "") == "hidden", "EV-MQ-008 is complete, and the notebook kept from him")
	check(Woodland.is_open("woodland_deep_open") and Woodland.is_open("woodland_passage_open"), "the deep woods and the passage are open")
	await _travel("W06")
	await _use("W06_door")
	_reload()
	await _boundary("P4 to P5", "EV-MQ-009", CABIN, "from_W06")

	print("P5 Across the River")
	check(_shut(["W07", "W08", "W12", "W13"]).is_empty(), "the river can be reached")
	await _go(Woodland.scene_path("W06"))
	await _travel("W07")
	await _use("W07_rope")
	await _travel("W08")
	await _use("W08_stone")
	await _travel("W12")
	await _walk(Vector2(1200, 440))
	for i in 600: # the professor on the far bank
		if _flag("river_silas_seen") and not scene.scripted and not scene.scene_dialogue.is_open:
			break
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await create_timer(0.03).timeout
	check(_flag("river_silas_seen") and not scene.scripted, "the professor stood on the far bank, and went")
	for i in 2:  # he looks at the gap, then mends it
		if not _flag("creek_bridge_fixed"):
			await _use("W12_bridge")
	check(_flag("creek_bridge_fixed"), "the rope and the stone mend the bridge")
	await _walk(Vector2(700, 430))
	await _listen()
	check(_flag("river_voice_heard"), "a voice calls across the water")
	await _use("W12_stones")
	await _solve("EV-PZ-004")
	await _use("W12_cache")
	check(_done("EV-MQ-009"), "EV-MQ-009 is complete")
	check(Woodland.is_open("woodland_hidden_trail_open"), "the hidden trail is open")
	await _boundary("P5 to P6", "EV-MQ-010", Woodland.scene_path("W12"), "from_W15")

	print("P6 The Living Garden")
	check(_shut(["W09", "W12", "W14", "W15", "W18", "W19", "W17"]).is_empty(), "every plant can be reached")
	for stop in [["W09", "W09_twinheart"], ["W15", "W15_lanternlily"], ["W14", "W14_hearthroot"]]:
		await _travel(stop[0])
		await _use(stop[1])
	await _to_the_village()
	await _enter("res://scenes/CommunityGarden.tscn", "from_map")
	await _use("cutting_tray")
	await _use("cutting_tray")
	check(_flag("memory_plants_done") and PLANTS.all(func(p): return int(save.state.inventory.get(p, 0)) == 1), "three plants from the woods and two from the tray")
	_reload()
	await _enter(Woodland.scene_path("W01"), "from_village")
	await _travel("W20")
	check(_node("finale").phase() == "off" and _node("finale").dusk == null and scene.interactables.all(func(i): return not String(i.get("action", "")).begins_with("finale:")), "the old garden shows nothing yet")
	await _travel("W19")
	await _use("W19_herbarium")
	await _solve("EV-PZ-005")
	await _use("W19_recess")
	check(not _done("EV-MQ-010"), "the letter goes to the professor")
	await _to_the_professor()
	check(_done("EV-MQ-010") and _flag("silas_confessed"), "EV-MQ-010 is complete")
	await _travel("W19")
	await _boundary("P6 to P7", "EV-MQ-011", Woodland.scene_path("W19"), "from_W18")

	print("P7 Remember Evervale")
	check(_shut(["W20"]).is_empty() and _shut(["W21"]) == ["W21"], "the old garden can be reached, the cave mouth cannot")
	await _travel("W06")
	await _use("W06_door")
	_reload()
	await _enter(CABIN, "from_W06")
	for puzzle in ["EV-PZ-006-A", "EV-PZ-006-B", "EV-PZ-006-C"]:
		await _use("cabin_table")
		await _solve(puzzle)
	check(_flag("evflag_090_truth_understood") and CONNECTED.all(func(id): return save.evidence_status(id) == "connected"), "the evidence is connected")
	await _use("cabin_mantel")
	check(int(save.state.inventory.get("lantern", 0)) == 1, "he has the lantern")
	await _go(Woodland.scene_path("W06"))
	await _travel("W20")
	await _use("finale_woman")
	await _use("finale_wary")
	await _use("finale_path")
	check(_flag("finale_voices_heard") and _flag("finale_voices_passed"), "they do not follow the voices")
	await _use("finale_beds")
	await _solve("EV-PZ-007")
	await _use("finale_promise")
	check(["evflag_092_guarded", "evflag_093_garden_restored", "evflag_094_new_pact", "evflag_095_five_flowers"].all(_flag) and not _flag("evflag_091_respectful"), "the garden is restored, the promise made, and he was wary")
	check(save.state.story_choices.get("finale_tone", "") == "guarded", "how he spoke is kept")
	await _boundary("P7 to P8", "EV-MQ-011", Woodland.scene_path("W20"), "from_W19")

	print("P8 The ending")
	await _to_the_village()
	await _enter("res://scenes/TownSquare.tscn", "from_map")
	await _listen()
	check(_flag("lantern_evening_done") and _step() == "Go home", "lantern evening")
	_reload()
	await _enter("res://scenes/ExteriorHome.tscn", "from_map")
	var waited := 0.0
	while not _flag("ending_seen") and waited < 20.0:
		if scene.scene_dialogue.is_open:
			said.append(scene.scene_dialogue._text_label.text)
			scene.scene_dialogue.advance()
		waited += root.get_process_delta_time()
		await process_frame
	check(_flag("ending_seen") and _flag("game_completed") and _done("EV-MQ-011"), "the ending, and EV-MQ-011 is complete")
	check(ending.requested == "res://scenes/StartScreen.tscn" and str(Engine.get_meta("evervale_open_panel", "")) == "credits", "the credits are asked for")
	Engine.remove_meta("evervale_open_panel")
	await create_timer(1.2).timeout
	await _boundary("P8 to the postgame", "", "res://scenes/ExteriorHome.tscn")
	check(tracker.current_step().is_empty() and not scene.scripted, "no objective, and he is free to walk")
	await _enter(Woodland.scene_path("W01"), "from_village")
	await _travel("W21")
	await _use("W21_hollow_mouth")
	check(scene.last_go_to == {"scene": "res://scenes/CaveInterior.tscn", "spawn": "from_entrance"}, "the cave mouth leads into the cave")

	print("The whole of it")
	check(save.state.completed_missions == ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"], "every main mission, once and in order")
	for mission in CHAPTERS:
		check(chapters.get(mission, 0) == CHAPTERS[mission], "%s is in chapter %d" % [mission, CHAPTERS[mission]])
		var title: String = root.get_node("/root/GameData").missions[mission].title
		check(notes.count("Completed: " + title) == 1, "%s is announced once" % title)
	check(save.state.inventory.values().all(func(count): return int(count) == 1), "one of each thing %s" % str(save.state.inventory))
	check(save.state.collected_clues.size() == 8 and save.state.collected_clues.all(func(id): return save.state.collected_clues.count(id) == 1), "the eight clues, once each")
	check(["CS-011", "CS-012", "CS-013", "CS-014", "CS-015", "CS-016", "CS-017"].all(func(id): return save.state.cutscenes_viewed.count(id) == 1), "every scene of Act II is noted once %s" % str(save.state.cutscenes_viewed))
	var patterns: Array = load("res://tests/reveal_rule_test.gd").BANNED.values().map(func(p): return RegEx.create_from_string(p))
	var told: Array = (said + notes).filter(func(text): return patterns.any(func(p): return p.search(text) != null))
	check(said.size() > 60 and told.is_empty(), "nothing said or announced gives the story away (%d lines, %d notices) %s" % [said.size(), notes.size(), str(told)])
	scene.queue_free()
	await process_frame
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
