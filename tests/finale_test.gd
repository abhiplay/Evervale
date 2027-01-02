extends SceneTree
## The old garden at dusk (scripts/finale.gd, EV-MQ-011 steps 3 to 7) piece by piece: nothing before the mission or without the lantern, the
## three ways to speak to her, the voices, the beds, the promise, and a reload in the middle of every beat.
## Run: Godot --headless --path . -s res://tests/finale_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010"]
const CABIN_FLAGS := ["cabin_door_opened", "cabin_study_seen", "cabin_clock_seen", "cabin_cabinet_seen", "cabin_photos_taken", "cabin_key_found",
	"cabinet_opened", "cabin_clock_opened", "cabin_reflection_seen", "cabin_hub_rewarded", "cabin_hub_open", "silas_hid_rewarded",
	"woodland_deep_open", "bridge_route_known", "storm_date_known", "creek_bridge_fixed", "memory_plants_done", "herbarium_seen", "garden_recess_opened"]
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]
const SOLVED := ["EV-PZ-002", "EV-PZ-003", "EV-PZ-004", "EV-PZ-005"]
const BOARD := [["EV-PZ-006-A", ["cloak", "fabric"]], ["EV-PZ-006-B", ["locket", "girl"]], ["EV-PZ-006-C", ["silas_papers", "she_lived"]]]
const CONNECTED := ["EV-PH-05", "EV-CL-002", "EV-CL-007", "EV-PH-04", "EV-CL-005", "EV-CL-006", "EV-CL-008"]
const CABIN := "res://scenes/HaleCabinInterior.tscn"
const W20 := "res://scenes/woodland/W20.tscn"
const TRUTH := "evflag_090_truth_understood"

var failures: Array[String] = []
var notes: Array[String] = []
var said: Array[String] = []
var save
var tracker
var P
var hud


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _setup(file: String) -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	hud = root.get_node("/root/Hud")
	save.save_path = "user://%s.json" % file
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String): notes.append(text))


## A save from the end of The Living Garden, with whatever flags and items come on top.
func _state(flags := [], items := [], completed := BEFORE) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for flag in CABIN_FLAGS + flags:
		save.state.world_state[flag] = true
	save.state.completed_missions = completed.duplicate()
	for item in PLANTS + ["silas_notebook", "letter_unsent", "cabinet_key", "specimen_list"] + items:
		save.state.inventory[item] = 1
	save.state.opened_items["silas_notebook"] = true
	for id in ["EV-PH-01", "EV-PH-02", "EV-PH-03"] + CONNECTED:
		save.state.evidence[id] = {"status": "discovered", "points": [], "hints": 0}
		if id.begins_with("EV-CL"):
			save.state.collected_clues.append(id)
	for id in SOLVED:
		P.attempt(id, P.definition(id).answer)
	tracker.update()


func _open(path: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	return scene


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


## Out, saved, loaded, and in again.
func _reload(scene, path: String):
	await _close(scene)
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	return await _open(path)


func _node(scene, script: String):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/%s.gd" % script:
			return child
	return null


func _items(scene, id: String) -> Array:
	return scene.interactables.filter(func(item): return item.get("id", "") == id)


func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _step() -> String:
	return str(tracker.current_step().get("title", ""))


## Reads the talk to its end.
func _listen(scene) -> void:
	for i in 80:
		if not scene.scene_dialogue.is_open:
			return
		said.append(scene.scene_dialogue._text_label.text)
		scene.scene_dialogue.advance()


## Hears a scene out that looks away between its lines (the tall figure, forest_spirit.gd), until Oliver is free again.
func _hear_out(scene) -> void:
	var until := Time.get_ticks_msec() + 25000
	while (scene.scripted or scene.scene_dialogue.is_open) and Time.get_ticks_msec() < until:
		_listen(scene)
		await process_frame


## Stands at a spot and uses what is nearest there, by the scene's own _do_action, as E does.
func _use(scene, id: String) -> bool:
	var there := _items(scene, id)
	if there.is_empty():
		return false
	scene.player.position = there[0].pos
	scene._update_nearby()
	var at: bool = scene.nearby.get("id", "") == id
	if at:
		scene._do_action(scene.nearby.action)
	return at


## The puzzle on the screen is solved there, tile by tile.
func _solve(answer: Array) -> void:
	for id in answer:
		hud.puzzle_screen._choose(id)
	hud.puzzle_screen._on_try()
	if hud.puzzle_screen.visible:
		hud.puzzle_screen.hide_puzzle()
	await process_frame


func _done() -> void:
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)

const TONES := {"finale_gentle": ["respectful", "evflag_091_respectful"], "finale_wary": ["guarded", "evflag_092_guarded"], "finale_open": ["open", ""]}


## True when the scene has nothing of the finale in it.
func _plain(scene) -> bool:
	var finale = _node(scene, "finale")
	return finale.dusk == null and finale.woman == null and not scene.interactables.any(func(i): return String(i.get("action", "")).begins_with("finale:"))


## Without the last letter The Living Garden is still the mission.
func _back_to_the_living_garden() -> void:
	save.state.collected_clues.erase("EV-CL-008")
	save.state.completed_missions = BEFORE.slice(0, 11)
	save.state.current_chapter = 5
	check(tracker.active_mission() == "EV-MQ-010", "The Living Garden is on")


func _initialize() -> void:
	await _setup("finale_test")
	var Finale = load("res://scripts/finale.gd")

	print("Before its time")
	for case in [["a new game", [], [], []], ["The Living Garden", [], [], BEFORE.slice(0, 11)], ["The Living Garden, with a lantern", [], ["lantern"], BEFORE.slice(0, 11)]]:
		_state(case[1], case[2], case[3])
		if case[0] == "a new game":
			save.state = save.new_game_state()
		else:
			_back_to_the_living_garden()
		var early = await _open(W20)
		_node(early, "finale")._tick()
		check(_plain(early) and not early.scene_dialogue.is_open, "%s: only the garden itself" % case[0])
		check(_node(early, "finale").act("finale:finale_promise") == "nothing" and not _flag("evflag_094_new_pact"), "%s: nothing can be done early" % case[0])
		await _close(early)

	print("Without a light")
	_state([TRUTH])
	var dark = await _open(W20)
	check(_plain(dark) and dark.scene_dialogue.is_open, "no dusk and nobody there; Amelia asks for a light")
	_listen(dark)
	await process_frame
	_node(dark, "finale")._tick()
	check(not dark.scene_dialogue.is_open, "she says so once on a visit")
	await _close(dark)

	print("Every place can be stood on, and is the nearest there")
	_state([TRUTH], ["lantern"])
	var w20 = await _open(W20)
	for now in Finale.USES:
		for id in Finale.USES[now]:
			var pos: Vector2 = Finale.USES[now][id].pos
			check(w20.is_walkable(pos), "%s is on the path" % id)
			for item in w20.interactables:
				if item.id != id and item.pos.distance_to(pos) < 30.0:
					check(false, "%s crowds %s" % [item.id, id])
	for spot in Finale.HER_WAY + [Finale.BY_FOUNTAIN]:
		check(w20.is_walkable(spot), "she walks on the path at %s" % spot)

	print("The three ways to speak to her")
	for id in TONES:
		_state([TRUTH], ["lantern"])
		await _close(w20)
		w20 = await _open(W20)
		var finale = _node(w20, "finale")
		check(finale.dusk != null and finale.woman != null and finale.woman.position == Finale.BY_FOUNTAIN, "it is dusk, and she stands by the fountain")
		check(_use(w20, "finale_woman") and _flag("finale_met"), "Oliver goes up to her")
		_listen(w20)
		w20 = await _reload(w20, W20)
		check(TONES.keys().all(func(t): return _items(w20, t).size() == 1) and _items(w20, "finale_woman").is_empty(), "after a reload there are three ways to answer")
		check(_step() == "Speak to the hooded woman", "the objective says so")
		check(_use(w20, id) and _flag("finale_tone_chosen"), "%s is chosen" % id)
		check(save.state.story_choices.get("finale_tone", "") == TONES[id][0], "it is kept as %s" % TONES[id][0])
		check(_flag("evflag_091_respectful") == (id == "finale_gentle") and _flag("evflag_092_guarded") == (id == "finale_wary"), "with the right flag")
		_node(w20, "finale")._tick()
		check(TONES.keys().all(func(t): return _items(w20, t).is_empty()), "the choice is made once")
		_listen(w20)

	print("The voices")
	_node(w20, "finale")._tick()
	check(_items(w20, "finale_path").size() == 1 and not _flag("finale_voices_heard"), "the way on is there before a voice is heard")
	w20.player.position = Finale.VOICES_AT
	w20.scripted = false
	_node(w20, "finale")._tick()
	check(_flag("finale_voices_heard") and w20.scene_dialogue.is_open, "near the beds a voice calls")
	check(_node(w20, "finale").spirit == null, "nobody is to be seen yet")
	await _hear_out(w20)
	var tall = _node(w20, "finale").spirit
	check(tall != null and tall.position == Finale.SPIRIT_AT and tall.modulate.a > 0.5, "then something tall stands on the east path")
	check(said.any(func(text): return text.contains("That isn't me")) and said.any(func(text): return text.contains("no nearer")), "Amelia answers, and the hooded woman holds it back")
	check(w20.camera.follow == w20.player and not w20.transitioning, "the view is back with Oliver")
	w20 = await _reload(w20, W20)
	check(_node(w20, "finale").spirit != null and not w20.scripted, "after a reload it is still there")
	check(_node(w20, "finale").woman.position == Finale.BY_BEDS and _items(w20, "finale_path").size() == 1, "after a reload in the middle he can still go on")
	check(_use(w20, "finale_path") and _flag("finale_voices_passed"), "they keep to the path")
	_listen(w20)
	_state([TRUTH, "finale_met", "finale_tone_chosen"], ["lantern"])
	await _close(w20)
	w20 = await _open(W20)
	said.clear()
	check(_use(w20, "finale_path") and _flag("finale_voices_passed"), "and he can go straight there")
	await _hear_out(w20)
	check(said.any(func(text): return text.contains("Leave the flowers")), "the voices are heard then too")

	print("The five beds")
	save.state.inventory.erase("plant_twinheart")
	_node(w20, "finale")._tick()
	check(_use(w20, "finale_beds") and not hud.puzzle_screen.visible and w20.scene_dialogue.is_open, "four plants are not enough")
	_listen(w20)
	save.state.inventory["plant_twinheart"] = 1
	check(_use(w20, "finale_beds") and hud.puzzle_screen.visible and hud.puzzle_screen.puzzle_id == "EV-PZ-007", "five open the puzzle")
	hud.puzzle_screen.hide_puzzle()
	await _close(w20)
	check(P.attempt("EV-PZ-007", PLANTS.map(func(p): return p.trim_prefix("plant_"))).ok and not _flag("evflag_095_five_flowers"), "solved, and the game closed at once")
	w20 = await _open(W20)
	check(_flag("evflag_095_five_flowers") and _step() == "Make the promise", "the flowers are planted on the next visit")
	_listen(w20)
	check(PLANTS.all(func(p): return int(save.state.inventory.get(p, 0)) == 1), "the plants stay in the bag")

	print("The promise")
	w20 = await _reload(w20, W20)
	notes.clear()
	check(_use(w20, "finale_promise") and _flag("evflag_094_new_pact") and _flag("evflag_093_garden_restored"), "it is made")
	await _hear_out(w20)
	check(_node(w20, "finale").spirit == null, "with the promise the tall figure is gone")
	check(notes.has("The village gathers in the square"), "and the square is next")
	check(_step() == "Join the lantern evening", "the objective says so")
	_node(w20, "finale")._tick()
	check(_node(w20, "finale").dusk != null and not w20.interactables.any(func(i): return String(i.get("action", "")).begins_with("finale:")), "it stays dusk, with nothing left to do")
	check(["CS-013", "CS-014", "CS-015"].all(func(id): return save.state.cutscenes_viewed.count(id) <= 1) and save.state.cutscenes_viewed.has("CS-015"), "the scenes are noted once")
	await _close(w20)
	save.state.world_state.erase("evflag_093_garden_restored")
	w20 = await _open(W20)
	check(_flag("evflag_093_garden_restored"), "a save cut short is put right")
	save.state.world_state["ending_seen"] = true
	_node(w20, "finale")._tick()
	await process_frame
	check(_plain(w20), "after the ending the evening is over")
	await _close(w20)
	_done()
