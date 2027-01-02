extends SceneTree
## The Living Garden piece by piece (scripts/living_garden.gd, EV-MQ-010): nothing is there before the mission, each thing is given once and can
## be reached and clicked, a plant already held is not offered again, the pressing stand wants all five, and the hiding place comes after it.
## Run: Godot --headless --path . -s res://tests/living_garden_test.gd

const BEFORE := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009"]
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]
const ORDER := ["clearwort", "twinheart", "hearthroot", "emberveil", "lanternlily"]

var failures: Array[String] = []
var save
var tracker
var P
var Woodland


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state(completed: Array, items := []) -> void:
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["creek_bridge_fixed"] = true
	save.state.world_state["shed_opened"] = true
	save.state.world_state["mud_event_done"] = true
	save.state.completed_missions = completed.duplicate()
	for item in items:
		save.state.inventory[item] = 1
	tracker.update()


func _setup(file: String) -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	P = load("res://scripts/puzzle.gd")
	Woodland = load("res://scripts/woodland.gd")
	save.save_path = "user://%s.json" % file


func _open(path: String, spawn := ""):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	if "dry_run" in scene:
		scene.dry_run = true
	root.add_child(scene)
	await process_frame
	await physics_frame
	return scene


func _wood(id: String, spawn := ""):
	return await _open("res://scenes/woodland/%s.tscn" % id, spawn)


func _close(scene) -> void:
	scene.queue_free()
	await process_frame


func _node(scene, script := "living_garden"):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/%s.gd" % script:
			return child
	return null


func _item(scene, id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("id", "") == id:
			return item
	return {}


func _flag(id: String) -> bool:
	return save.state.world_state.get(id, false) == true


func _has(id: String) -> int:
	return int(save.state.inventory.get(id, 0))


func _dismiss(scene) -> void:
	for i in 60:
		if not scene.scene_dialogue.is_open:
			return
		scene.scene_dialogue.advance()


## Stands at a spot and uses what is nearest there, by the scene's own _do_action, as E does. False when that is not `id`.
func _use(scene, id: String, script := "living_garden") -> bool:
	_node(scene, script)._tick()
	scene.player.position = _item(scene, id).get("pos", Vector2.ZERO)
	scene._update_nearby()
	var at: bool = scene.nearby.get("id", "") == id
	if at:
		scene._do_action(scene.nearby.action)
	return at


func _done() -> void:
	save.state = save.new_game_state()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _initialize() -> void:
	await _setup("living_garden_test")
	var asked: Array[String] = []
	root.get_node("/root/HudEvents").puzzle_requested.connect(func(id: String): asked.append(id))
	var Garden = load("res://scripts/living_garden.gd")

	print("Before the mission")
	for id in ["W09", "W14", "W15", "W17", "W18", "W19"]:
		_state(BEFORE.slice(0, 10))
		var scene = await _wood(id)
		check(_node(scene) != null and not scene.interactables.any(func(i): return String(i.get("action", "")).begins_with("garden:")), "%s has nothing to pick up yet" % id)
		check(_node(scene).act("garden:W14_machete") in ["nothing", ""] and _has("machete") == 0, "%s: asking for it gives nothing" % id)
		await _close(scene)

	print("Each thing, once")
	for id in Garden.PICKUPS:
		var pickup: Dictionary = Garden.PICKUPS[id]
		_state(BEFORE, ["specimen_list"])
		var scene = await _wood(pickup.in)
		_node(scene)._tick()
		var item := _item(scene, id)
		check(not item.is_empty() and scene.is_walkable(item.pos), "%s is there, on ground he can stand on" % id)
		check(scene.click_target(pickup.art + Vector2(0, -12)).pos == pickup.pos, "%s: a click on it walks to it" % id)
		check(scene.click_walker.go_to(item.pos), "%s: there is a way to it" % id)
		scene.click_walker.cancel()
		for other in scene.interactables:
			if other.id != id and other.pos.distance_to(item.pos) < 40.0:
				check(false, "%s crowds %s" % [id, other.id])
		check(_use(scene, id) and _has(pickup.item) == 1 and scene.scene_dialogue.is_open, "%s is picked up" % id)
		_dismiss(scene)
		_node(scene)._tick()
		check(_item(scene, id).is_empty() and _node(scene).act("garden:" + id) == "nothing" and _has(pickup.item) == 1, "%s is given only once" % id)
		check(tracker._fill("{plants_found}") == ("0" if pickup.item == "machete" else "1"), "%s: the count follows" % id)
		await _close(scene)
		scene = await _wood(pickup.in)
		check(_item(scene, id).is_empty(), "%s is gone on the next visit" % id)
		await _close(scene)

	print("Held already")
	_state(BEFORE, ["specimen_list", "plant_clearwort"])
	var w18 = await _wood("W18")
	check(_item(w18, "W18_clearwort").is_empty(), "a plant raised from a cutting does not grow here too")
	await _close(w18)

	print("The fifth plant from the woods")
	_state(BEFORE, ["specimen_list"] + PLANTS.slice(0, 4))
	var w15 = await _wood("W15")
	check(not _flag("memory_plants_done"), "four are not enough")
	check(_use(w15, "W15_lanternlily") and _flag("memory_plants_done"), "the fifth completes the list")
	check(str(tracker.current_step().get("title", "")) == "Arrange the herbarium", "the herbarium is next")
	await _close(w15)
	_state(BEFORE, ["specimen_list"] + PLANTS)
	w15 = await _wood("W15")
	check(_flag("memory_plants_done"), "a save with five plants and no mark is put right")
	await _close(w15)

	print("The pressing stand")
	_state(BEFORE, ["specimen_list"] + PLANTS.slice(0, 4))
	var w19 = await _wood("W19")
	check(w19.is_walkable(_item(w19, "W19_herbarium").pos) and w19.is_walkable(Garden.RECESS_POS), "both spots can be stood on")
	check(_use(w19, "W19_herbarium") and w19.scene_dialogue.is_open and asked.is_empty(), "with four plants there is no puzzle")
	_dismiss(w19)
	check(not _flag("herbarium_seen") and _item(w19, "W19_recess").is_empty(), "and nothing else happens")
	check(_node(w19).act("garden:W19_recess") == "nothing" and not _flag("garden_recess_opened"), "the hiding place cannot be opened early")
	save.state.inventory[PLANTS[4]] = 1
	check(_use(w19, "W19_herbarium") and w19.scene_dialogue.is_open and asked.is_empty(), "with five they talk first")
	_dismiss(w19)
	await process_frame
	check(asked == ["EV-PZ-005"], "then the puzzle opens")
	root.get_node("/root/Hud").puzzle_screen.hide_puzzle()
	check(_use(w19, "W19_herbarium") and asked.size() == 2, "the next time it opens at once")
	root.get_node("/root/Hud").puzzle_screen.hide_puzzle()
	check(not P.attempt("EV-PZ-005", ["twinheart", "clearwort", "hearthroot", "emberveil", "lanternlily"]).ok, "a wrong order does not do")
	_node(w19)._tick()
	check(_item(w19, "W19_recess").is_empty(), "no hiding place yet")
	check(P.attempt("EV-PZ-005", ORDER).ok, "the order they bloom")
	_node(w19)._tick()
	await process_frame
	check(not _item(w19, "W19_recess").is_empty() and str(tracker.current_step().get("title", "")) == "Search behind the arch", "something opened behind the arch")
	check(PLANTS.all(func(p): return _has(p) == 1), "pressing uses no plant up")
	check(w19.click_target(Garden.RECESS_ART).pos == Garden.RECESS_POS, "a click on the gap walks to it")

	for x in [-55, 0, 55]:
		check(w19.click_target(Garden.STAND_ART + Vector2(x, -40)).pos == Garden.STAND_POS, "a click on the stand walks to it (%d)" % x)

	print("The letter")
	check(_use(w19, "W19_recess") and save.state.collected_clues.count("EV-CL-008") == 1, "the letter is found")
	check(not save.state.completed_missions.has("EV-MQ-010") and str(tracker.current_step().get("title", "")) == "Take the letter to the professor", "it goes to the professor")
	save.state.world_state["silas_confessed"] = true # the talk at the College: tests/silas_test.gd
	tracker.update()
	check(save.state.completed_missions.has("EV-MQ-010") and tracker.active_mission() == "EV-MQ-011" and int(save.state.current_chapter) == 6, "the mission is complete, chapter 6 begins")
	_dismiss(w19)
	await process_frame
	check(_use(w19, "W19_recess") and save.state.collected_clues.count("EV-CL-008") == 1, "and found only once")
	_dismiss(w19)
	await process_frame
	check(_use(w19, "W19_herbarium") and asked.size() == 2, "the stand stays as it is")
	_dismiss(w19)
	await _close(w19)
	save.state.collected_clues.erase("EV-CL-008")
	w19 = await _wood("W19")
	check(save.state.collected_clues.has("EV-CL-008"), "a save that lost the letter gets it back")
	await _close(w19)
	var w14 = await _wood("W14")
	check(not _item(w14, "W14_machete").is_empty(), "the machete can still be taken after the mission")
	await _close(w14)
	_done()
