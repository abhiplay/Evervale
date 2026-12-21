extends SceneTree
## Checks the townsfolk who walk about (NpcWander, NpcSprite) in the Town Square: the townsman and the townswoman both set
## off from where they stand, stay inside their radius and on clear pavement (no solid, shop door, exit or other person's feet)
## through a long simulation with three seeds, pause 2 to 6 seconds between walks, face the way they move, stop and face Amelia
## when she is near or a dialogue opens, and resume. Rose, Henry and Elder Ashby stand still.
## Run: Godot --headless --path . -s res://tests/npc_wander_test.gd

var failures: Array[String] = []
const DT := 1.0 / 30.0
const SIM_SECONDS := 600.0


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _build() -> Array:
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.world_state["mission_complete:EV-MQ-003"] = true
	save.state.pending_spawn = "from_map"
	var town = load("res://scenes/TownSquare.tscn").instantiate()
	root.add_child(town)
	current_scene = town
	for i in 4:
		await process_frame
	town.set_physics_process(false)
	var people_script = load("res://scripts/scene_people.gd")
	var people = null
	for child in town.get_children():
		if child.get_script() == people_script:
			people = child
	return [town, people]


func _free_town(town) -> void:
	town.queue_free()
	await process_frame
	await process_frame


func _expected_rows(dir: Vector2) -> Array:
	# The row(s) a move may play: the dominant axis, either one when the axes are nearly equal (the figure keeps its row).
	var rows: Array = []
	if absf(absf(dir.x) - absf(dir.y)) < 0.15 * dir.length():
		rows = ["walk_left" if dir.x < 0 else "walk_right", "walk_up" if dir.y < 0 else "walk_down"]
	elif absf(dir.x) > absf(dir.y):
		rows = ["walk_left" if dir.x < 0 else "walk_right"]
	else:
		rows = ["walk_up" if dir.y < 0 else "walk_down"]
	return rows


func _initialize() -> void:
	await process_frame
	var wander_script = load("res://scripts/npc_wander.gd")
	var ids := ["townsman_business", "townswoman_shorts"]

	print("Frames")
	wander_script.test_seed = 1
	var built: Array = await _build()
	var town = built[0]
	var people = built[1]
	check(people != null, "the scene's people are running")
	for id in ids:
		var sprite = town.find_child("Person_" + id, true, false)
		check(sprite != null, id + " is drawn in the Town Square")
		if sprite == null:
			quit(1)
			return
		var frames: SpriteFrames = sprite.sprite_frames
		check(frames.get_frame_count("idle") == 1, id + ": the idle is the single standing frame of the Figma sheet")
		check(frames.get_frame_count("walk_down") == 8 and frames.get_frame_count("walk_up") == 8
				and frames.get_frame_count("walk_left") == 8 and frames.get_frame_count("walk_right") == 8, id + ": 8 frames in each of the four walk rows")
		check(frames.get_frame_texture("idle", 0).get_size() == Vector2(97, 91), id + ": every frame is 97 by 91, feet on the bottom edge")
	check(people._wanderers.size() == 2, "exactly the townsman and the townswoman walk about (%d wanderers)" % people._wanderers.size())
	var clear_start := true
	for wanderer in people._wanderers:
		for _i in 2:
			wanderer.step(DT)
		clear_start = clear_start and wanderer._free(wanderer._sprite.position)
	check(clear_start, "both start on clear pavement (the townswoman used to start boxed in between the sandwich board and a bench)")

	print("Stationary people")
	for id in ["henry_collins", "rose_west", "elder_ashby"]:
		var person = town.find_child("Person_" + id, true, false)
		if person == null:
			continue
		var start: Vector2 = person.position
		for i in 900:
			people._process(DT)
		check(person.position == start, id + " has no wander radius and stays where they stand")
	await _free_town(town)

	for seed_value in [1, 7, 42]:
		print("Simulation, seed %d (%d simulated seconds)" % [seed_value, int(SIM_SECONDS)])
		wander_script.test_seed = seed_value
		built = await _build()
		town = built[0]
		people = built[1]
		var player_far: Vector2 = Vector2(760, 660)
		town.player.position = player_far
		var state := {}
		for wanderer in people._wanderers:
			var sprite: NpcSprite = wanderer._sprite
			state[sprite.name] = {"w": wanderer, "sprite": sprite, "home": sprite.position, "radius": wanderer._radius,
				"away": 0.0, "first_move": -1.0, "bad_solid": 0, "bad_trigger": 0, "bad_overlap": 0, "too_fast": 0,
				"bad_row": 0, "bad_stand": 0, "last": sprite.position, "pauses": [], "pause_len": 0.0, "was_walking": false,
				"walk_rows": {}, "outside": 0}
		var t := 0.0
		var steps := int(SIM_SECONDS / DT)
		for i in steps:
			people._process(DT)
			t += DT
			var rects := {}
			for name in state:
				var s: Dictionary = state[name]
				var spr: NpcSprite = s.sprite
				var here: Vector2 = spr.position
				var home: Vector2 = s.w._home
				s.away = maxf(s.away, home.distance_to(here))
				if s.first_move < 0.0 and here.distance_to(s.home) > 20.0:
					s.first_move = t
				if home.distance_to(here) > s.radius + 1.0:
					s.outside += 1
				if not wander_script.body_is_clear(town, here):
					s.bad_solid += 1
				if wander_script.on_trigger(town, here):
					s.bad_trigger += 1
				var moved: Vector2 = here - s.last
				if moved.length() > 55.0 * DT + 0.01:
					s.too_fast += 1
				if s.w._walking and moved.length() > 0.01:
					if not (spr.animation in _expected_rows(moved)) or not spr.is_playing():
						s.bad_row += 1
					s.walk_rows[spr.animation] = true
				elif not s.w._walking and spr.is_playing() and spr.animation != "idle":
					s.bad_stand += 1
				s.last = here
				# Pause lengths: from the walk's end to the next walk's start.
				if s.w._walking and not s.was_walking:
					s.pauses.append(s.pause_len)
					s.pause_len = 0.0
				elif not s.w._walking:
					s.pause_len += DT
				s.was_walking = s.w._walking
				rects[name] = SceneWalkers.feet_rect(s.w.feet)
			var names := state.keys()
			if rects[names[0]].intersects(rects[names[1]]):
				state[names[0]].bad_overlap += 1
		for name in state:
			var s: Dictionary = state[name]
			var label: String = "%s seed %d" % [name, seed_value]
			check(s.first_move >= 0.0 and s.first_move < 60.0, "%s walks away from home within a minute (after %.0f s)" % [label, s.first_move])
			check(s.away > 30.0, "%s wanders well out (furthest %.0f px of %.0f)" % [label, s.away, s.radius])
			check(s.outside == 0, "%s stays inside the radius (%d steps outside)" % [label, s.outside])
			check(s.bad_solid == 0, "%s is clear of solids on every step (%d not)" % [label, s.bad_solid])
			check(s.bad_trigger == 0, "%s never stands on a shop door or the way out (%d steps)" % [label, s.bad_trigger])
			check(s.bad_overlap == 0, "the two never overlap feet (%d steps)" % s.bad_overlap)
			check(s.too_fast == 0, "%s walks at a walking pace" % label)
			check(s.bad_row == 0, "%s plays the walk row of the way it moves (%d steps wrong)" % [label, s.bad_row])
			check(s.bad_stand == 0, "%s is standing, not walking, while paused (%d steps)" % [label, s.bad_stand])
			check(s.walk_rows.size() >= 3, "%s walks in several directions (%s)" % [label, ", ".join(s.walk_rows.keys())])
			var pauses: Array = s.pauses.slice(1)
			var low := 99.0
			var high := 0.0
			for p in pauses:
				low = minf(low, p)
				high = maxf(high, p)
			check(pauses.size() > 20 and low >= 2.0 - 0.07, "%s pauses at least 2 s (shortest %.2f s of %d)" % [label, low, pauses.size()])
			check(high <= 6.0 * 3.0 + 0.1, "%s pauses at most a few times 6 s even when a walk could not start (longest %.2f s)" % [label, high])
		await _free_town(town)

	print("Dialogue and Amelia near")
	wander_script.test_seed = 3
	built = await _build()
	town = built[0]
	people = built[1]
	town.player.position = Vector2(760, 690)
	var wanderer = people._wanderers[1]
	var spr: NpcSprite = wanderer._sprite
	var guard := 0
	while not wanderer._walking and guard < 3000:
		people._process(DT)
		guard += 1
	for i in 20:
		people._process(DT)
	check(wanderer._walking and spr.is_playing(), "the townswoman is walking before the dialogue")
	town.scene_dialogue.is_open = true
	var frozen: Vector2 = spr.position
	var feet_before: Vector2 = wanderer.feet.position
	for i in 300:
		people._process(DT)
	check(spr.position == frozen and wanderer.feet.position == feet_before, "she stands still while a dialogue is open")
	check(not spr.is_playing(), "and her walk animation is stopped")
	town.scene_dialogue.is_open = false
	people._process(DT)
	for i in 5:
		people._process(DT)
	check(spr.position != frozen and spr.is_playing(), "she walks on when the dialogue closes")
	# Amelia walks up to her: she stops and faces her, on each side.
	var checked := 0
	for offset in [Vector2(40, 0), Vector2(-40, 0), Vector2(0, 40), Vector2(0, -40)]:
		town.player.position = spr.position + offset
		for i in 5:
			people._process(DT)
		var held: Vector2 = spr.position
		for i in 60:
			people._process(DT)
		var want := "walk_right" if offset.x > 0 else "walk_left" if offset.x < 0 else "walk_down" if offset.y > 0 else "walk_up"
		if spr.position == held and not spr.is_playing() and spr.animation == want:
			checked += 1
		town.player.position = Vector2(760, 690)
		for i in 120:
			people._process(DT)
	check(checked == 4, "she stops and faces Amelia whichever side she comes from (%d of 4)" % checked)
	var before_leave: Vector2 = spr.position
	for i in 600:
		people._process(DT)
	check(spr.position != before_leave, "and she goes about her walking again when Amelia leaves")
	await _free_town(town)
	wander_script.test_seed = -1

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
