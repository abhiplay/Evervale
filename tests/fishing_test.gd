extends SceneTree
## Fishing (scripts/fishing.gd, fishing_log.gd, fish_shoal.gd, ui/fishing_panel.gd, data/fish.json) and Walter's side quest S07: the fish and
## their weights, how hard each kind is to land for a careful, a clumsy and a careless hand, every way a cast can end, the whole quest
## from the rod to the keepsake, the wagers after it, and that nothing is lost by a save. The time inside a cast is stepped by hand, so
## this takes seconds. Run: Godot --headless --path . -s res://tests/fishing_test.gd

const STEP := 1.0 / 60.0

var failures: Array[String] = []
var save
var events
var tracker
var Log
var Quests


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _state() -> void:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true, "walter_met": true}, true)
	save.state.cutscenes_viewed = ["CS-001", "CS-002", "CS-003"]
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-002"]


func _open(id: String) -> Node:
	save.state.pending_spawn = ""
	var scene: Node = load("res://scenes/%s.tscn" % id).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 5:
		await physics_frame
	scene.get_node("Fishing").set_process(false)
	return scene


func _close(scene: Node) -> void:
	root.remove_child(scene)
	scene.free()
	current_scene = null


func _key(code: int) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


## Steps the time of a cast on while this holds, for half a minute at the most.
func _step_while(f: Node, holds: Callable) -> void:
	for i in 1800:
		if not holds.call():
			return
		f._process(STEP)
	check(false, "stage %d comes to an end" % f.stage)


## Winds in the fish on the hook. A careful hand watches the line and lets go when it runs, a clumsy one is a third of a second late, a
## careless one only holds. Returns the stage it ends in.
func _wind(f: Node, hand: String) -> int:
	var late: Array = []
	var frames := 0
	while f.stage == f.Stage.REEL and frames < 60 * 90:
		var want: bool = true if hand == "careless" else (f.tension < 0.62 and not (f.running and f.tension > 0.3))
		late.append(want)
		if hand == "clumsy" and late.size() > 20:
			want = late[late.size() - 20]
		if want != f._holding:
			f.press(want)
		f._process(STEP)
		frames += 1
	return f.stage


## Casts until a fish is on the card. False when it does not come to that in so many casts.
func _catch(f: Node, casts := 12) -> bool:
	for i in casts:
		if f.stage != f.Stage.AIM:
			return false
		_step_while(f, func(): return f.reach < 0.9)
		f.press(true)
		f.press(false)
		_step_while(f, func(): return f.stage == f.Stage.FLY or f.stage == f.Stage.WAIT)
		if f.stage != f.Stage.BITE:
			return false
		f.press(true)
		f.press(false)
		_wind(f, "careful")
		_step_while(f, func(): return f.stage == f.Stage.LAND)
		if f.stage == f.Stage.SHOW:
			return true
	return false


## Reads whatever is said until he can walk again.
func _read(scene: Node) -> void:
	for i in 1500:
		await process_frame
		if not scene.scripted and not scene.scene_dialogue.is_open:
			return
		if scene.scene_dialogue.is_open and i % 3 == 0:
			await _key(KEY_E)
	check(false, "the talk comes to an end")


## Walks up to Walter and presses E.
func _walter(cove: Node) -> void:
	cove.player.position = Vector2(735, 530)
	cove.get_node("SideQuests").refresh()
	for i in 3:
		await physics_frame
	check(cove.nearby.get("id", "") == "walter_brooks", "beside the bench E is for Walter")
	await _key(KEY_E)
	await _read(cove)


## Fishes at the scene's first spot until the flag is set.
func _until(scene: Node, flag: String) -> int:
	var f = scene.get_node("Fishing")
	var fish := 0
	while save.state.world_state.get(flag, false) != true and fish < 25:
		if f.stage == f.Stage.OFF:
			f.start(0)
		if not _catch(f):
			break
		fish += 1
		f.press(true)
		f.press(false)
		if f.stage == f.Stage.OFF: # this was the one, and he has something to say
			await _read(scene)
	f.stop()
	return fish


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	events = root.get_node("/root/HudEvents")
	tracker = load("res://scripts/mission_tracker.gd")
	Log = load("res://scripts/fishing_log.gd")
	Quests = load("res://scripts/side_quests.gd")
	save.save_path = "user://fishing_test.json"
	var rng := RandomNumberGenerator.new()
	rng.seed = 11

	print("The fish")
	_state()
	var data: Dictionary = Log.data()
	var names := {}
	for one in data.fish:
		names[one.name] = true
		var light := 99.0
		var heavy := 0.0
		var kinds := {}
		for i in 400:
			var w: float = Log.weigh(one, rng)
			light = minf(light, w)
			heavy = maxf(heavy, w)
			kinds[w] = true
		if light < one.min or heavy > one.max or heavy < lerpf(one.min, one.max, 0.8) or kinds.size() < 30 or not ResourceLoader.exists(Log.icon(one.id)):
			check(false, "%s: %.2f to %.2f kg, %d different, picture" % [one.name, light, heavy, kinds.size()])
	check(names.size() == data.fish.size() and data.fish.size() == 12, "12 kinds, each with a name and a picture, and a different weight each time")
	for water in ["lake", "beach"]:
		var seen := {}
		for i in 3000:
			var id: String = Log.pick(water, rng.randf(), rng).id
			seen[id] = seen.get(id, 0) + 1
		check(seen.keys().all(func(id): return Log.fish(id).water == water) and not seen.has("old_lantern"), "only fish of the %s bite there: %s" % [water, str(seen)])
		check(seen.size() == data.fish.filter(func(one): return one.water == water and not one.has("needs")).size(), "and every one of them can come")
	for entry in data.wanted + data.wagers:
		var one: Dictionary = Log.fish(entry.fish)
		if one.is_empty() or float(entry.min) > lerpf(one.min, one.max, 0.55):
			check(false, "%s asks for a fish that can be had" % entry.id)
	var GameData = root.get_node("/root/GameData")
	check(data.wagers.all(func(entry): return GameData.characters.has(entry.who)), "the wagers are with people of the town")

	print("Without a rod")
	var pier = await _open("Lake")
	check(not pier.interactables.any(func(item): return item.get("action", "") == "fish"), "there is nothing to fish with")
	var shoal: Node2D = pier.get_node("FishShoal")
	check(shoal.fish.size() >= 7, "%d fish swim in the lake" % shoal.fish.size())
	save.add_item("walter_rod")
	pier.get_node("Fishing")._offer()
	check(pier.interactables.any(func(item): return item.get("action", "") == "fish"), "with the rod he can fish from the pier")
	_close(pier)

	print("Every spot can be walked to, and the float lands on the water")
	var Water = load("res://scripts/water_flow.gd")
	for id in ["Lake", "LakeSW", "Beach"]:
		var place = await _open(id)
		for spot in data.spots[place.SCENE_ID]:
			var goals: Array[Vector2] = [Vector2(spot.pos[0], spot.pos[1])]
			check(place.click_walker.fits(goals[0]) and not place.click_walker.route(place.player.position, goals).is_empty(), "%s: he can stand there" % id)
			var wet := PackedVector2Array(Water.area_of(place.PICTURE_PATH).wet[0].map(func(p): return Vector2(p[0], p[1])))
			var far := Vector2(spot.cast[0], spot.cast[1])
			check(Geometry2D.is_point_in_polygon(far, wet) and Geometry2D.is_point_in_polygon(goals[0].lerp(far, 0.55), wet), "%s: a short and a long cast both reach the water" % id)
		var out := 0
		for i in 400:
			place.get_node("FishShoal")._process(0.1)
			for one in place.get_node("FishShoal").fish:
				if not Geometry2D.is_point_in_polygon(one.at, PackedVector2Array(Water.area_of(place.PICTURE_PATH).wet[0].map(func(p): return Vector2(p[0], p[1])))):
					out += 1
		check(out == 0, "%s: no fish swims ashore" % id)
		_close(place)

	print("One cast")
	pier = await _open("Lake")
	var f = pier.get_node("Fishing")
	f.rng.seed = 3
	pier.player.position = Vector2(480, 540)
	for i in 3:
		await physics_frame
	await _key(KEY_E)
	check(f.stage == f.Stage.AIM and events.screen_open and not pier.sprite.visible, "E at the end of the pier: he takes up the rod")
	var stood: Vector2 = pier.player.position
	f._process(0.2)
	await _key(KEY_SPACE)
	check(f.stage == f.Stage.FLY, "the space bar casts too")
	_step_while(f, func(): return f.stage == f.Stage.FLY)
	check(f.stage == f.Stage.WAIT, "the float lies on the water")
	f.press(true)
	f.press(false)
	check(f.stage == f.Stage.AIM and "Too soon" in f.panel._words.text, "striking too soon wins nothing, and says why")
	f.press(true)
	f.press(false)
	_step_while(f, func(): return f.stage != f.Stage.BITE)
	for i in 70:
		f._process(STEP)
	check(f.stage == f.Stage.AIM and "bait" in f.panel._words.text, "waiting too long loses it")
	check(_catch(f), "a careful hand lands one")
	check(f.panel._card != null and f.panel._card.find_child("Weight", true, false).text == Log.kilos(f.weight) and f.panel._card.find_child("FishName", true, false).text == f.hooked.name, "the card says what it is and what it weighs: %s, %s" % [f.hooked.name, Log.kilos(f.weight)])
	var had: Dictionary = Log.book().caught[f.hooked.id]
	check(int(had.count) == 1 and is_equal_approx(had.best, f.weight) and Log.fame() > 0, "it is in the book, and worth %d fame" % Log.fame())
	await _key(KEY_B)
	check(f.panel.book_open and f.panel._book.find_child("Fish_" + f.hooked.id, true, false).get_child(1).text == f.hooked.name, "B opens the fish book")
	await _key(KEY_ESCAPE)
	check(not f.panel.book_open and f.stage == f.Stage.SHOW, "Esc closes the book only")
	await _key(KEY_ESCAPE)
	check(f.stage == f.Stage.OFF and not events.screen_open and not pier.scripted and pier.sprite.visible and pier.player.position == stood, "Esc again, and he can walk away")
	var light: Dictionary = Log.record("penny_roach", 0.3)
	var more: Dictionary = Log.record("penny_roach", 0.5)
	var less: Dictionary = Log.record("penny_roach", 0.2)
	check(more.record and not more.first and not less.record and float(Log.book().caught.penny_roach.best) == 0.5 and int(light.fame) > 0, "a heavier one is a new best, a lighter one is not")

	print("How hard they pull")
	for hand in ["careful", "clumsy", "careless"]:
		var landed := {}
		var slowest := 0.0
		for one in data.fish:
			landed[one.id] = 0
			for i in 25:
				f.spot = data.spots.lake[0]
				if f._oliver == null:
					f._stand()
				f.hooked = one
				f._aimed = Vector2(300, 590)
				f._strike()
				if _wind(f, hand) == f.Stage.LAND:
					landed[one.id] += 1
					slowest = maxf(slowest, f._clock)
				if f._icon != null:
					f._icon.free()
					f._icon = null
		print("       ", hand, ", landed of 25: ", landed)
		var meek: int = landed.penny_roach
		var wild: int = landed.moonveil
		if hand == "careful":
			check(landed.values().all(func(n): return n >= 23), "whoever watches the line lands them all")
		elif hand == "clumsy":
			check(meek >= 20 and wild >= 4 and wild <= 20, "slow fingers land the small ones, and some of the great ones")
		else:
			check(landed.values().all(func(n): return n == 0), "only holding on breaks the line, whatever the fish")
	f.stop()
	_close(pier)

	print("The One That Got Away (S07)")
	_state()
	var cove = await _open("LakeSW")
	f = cove.get_node("Fishing")
	await _walter(cove)
	check(tracker.active_side() == ["S07"] and int(save.state.inventory.get("walter_rod", 0)) == 1 and int(save.state.inventory.get("fish_book", 0)) == 1, "Walter lends him a rod and gives him the book")
	f._offer()
	var many := await _until(cove, "fish_perch")
	check(save.state.world_state.get("fish_perch", false) == true, "a Bramble Perch, after %d fish" % many)
	check(tracker.side_step("S07").destination == "beach", "the page sends him to the beach")
	check(not Log.data().fish.any(func(one): return one.has("needs") and Log.book().caught.has(one.id)), "Old Lantern has not shown himself")
	_close(cove)
	var beach = await _open("Beach")
	check(Log.wanted("beach")[0].fish == "greyback_bass", "at the beach it is the bass he wants")
	Log.book()["misses"] = 0
	var small: Dictionary = Log.record("greyback_bass", 1.2)
	check(small.wanted.is_empty() and save.state.world_state.get("fish_bass", false) != true, "one of 1.2 kg is too small")
	many = await _until(beach, "fish_bass")
	check(float(Log.book().caught.greyback_bass.best) >= 1.5, "a Greyback Bass of %s, after %d fish" % [Log.kilos(Log.book().caught.greyback_bass.best), many])
	_close(beach)
	save.save_game()
	save.state = save.new_game_state()
	save.load_game()
	check(float(Log.book().caught.greyback_bass.best) >= 1.5 and tracker.active_side() == ["S07"], "all of it is there after loading the game")
	cove = await _open("LakeSW")
	await _walter(cove)
	check(save.state.world_state.get("lantern_told", false) == true and Log.wanted("lake")[0].fish == "old_lantern", "he tells of Old Lantern")
	many = await _until(cove, "fish_lantern")
	check(save.state.world_state.get("fish_lantern", false) == true, "Old Lantern, after %d fish" % many)
	check(many <= 20, "and not too long a wait")
	var fame: int = Log.fame()
	await _walter(cove)
	check(save.state.completed_missions.has("S07") and int(save.state.inventory.get("carved_fish", 0)) == 1 and int(save.state.inventory.get("walter_rod", 0)) == 1, "the quest is done: the carved fish, and the rod to keep")
	check(Log.fame() == fame + 50 and int(save.state.character_trust.get("walter_brooks", 0)) == 20, "50 fame, and Walter's trust")

	print("The wagers")
	await _walter(cove)
	var bet: Dictionary = Log.wager()
	check(bet.get("id", "") == data.wagers[0].id, "Walter has a wager: " + str(bet.get("ask", "")))
	check(Log.wanted("lake").any(func(entry): return entry.fish == bet.fish), "that fish is wanted")
	check(Log.ask_walter() == data.wager_wait[0], "he does not press him")
	save.state.day = 2
	check(Log.ask_walter() == bet.ask, "the next day he says again which fish it is")
	Log.record(bet.fish, float(bet.min) + 0.1)
	fame = Log.fame()
	await _walter(cove)
	check(Log.fame() == fame + 15 and Log.wager().is_empty() and int(save.state.character_trust.get(bet.who, 0)) == 3, "won: fame, and a friend")
	check(Log.ask_walter() == "", "one a day")
	save.state.day = 3
	Log.ask_walter()
	check(Log.wager().get("id", "") == data.wagers[1].id, "and another the next day")
	_close(cove)

	print("The menu")
	var Facts = load("res://scripts/ui/pause_menu_facts.gd")
	var page: Dictionary = Facts.fishing(save.state)
	check(page.caught.size() == Log.book().caught.size() and Log.rank() in page.standing, "the notes list his fish: " + str(page.standing))
	check(Facts.fishing(save.new_game_state()).is_empty(), "and say nothing before the first")
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
