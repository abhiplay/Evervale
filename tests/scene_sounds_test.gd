extends SceneTree
## Checks the sounds of the places (scripts/scene_sounds.gd, data/scene_sounds.json): every sound the data names is there, the loops go
## round, only real scenes are named, places cross over, doors and shop bells ring, steps follow his feet, pets answer, a lock is
## heard once and not when a save is loaded.
## Run: Godot --headless --path . -s res://tests/scene_sounds_test.gd

var failures := 0
var sounds
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _initialize() -> void:
	await process_frame
	sounds = root.get_node("/root/SceneSounds")
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://scene_sounds_test.json"
	_new_state()
	var data: Dictionary = sounds._data

	print("The sounds")
	var named := {}
	for part in [data.loops, data.night]:
		for id in part.values():
			for loop in id:
				named["loop_" + loop] = true
				var stream = load(sounds.FOLDER + "loop_%s.res" % loop)
				if stream == null or stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or absf(stream.loop_end / float(stream.mix_rate) - stream.get_length()) > 0.01:
					check(false, "loop %s goes round" % loop)
	var ones := {"door": true, "chime": true}
	for list in data.calls.values() + data.pets.values():
		for id in list:
			ones[id] = true
	for id in data.flags.values():
		ones[id] = true
	for id in data.ground.values():
		ones["step_" + id] = true
	# What a side quest plays as its scene changes, and what the story plays itself.
	if FileAccess.get_file_as_string("res://scripts/side_quests.gd").contains("SceneSounds.play(step.change_sound)"):
		for found in RegEx.create_from_string('"change_sound":"(\\w+)"').search_all(FileAccess.get_file_as_string("res://data/side_quests.json")):
			ones[found.get_string(1)] = true
	var opening := FileAccess.get_file_as_string("res://scripts/opening_sequence.gd")
	for id in ["door_open", "door_close"]:
		if opening.contains('SceneSounds.play("%s"' % id):
			ones[id] = true
	var moving := FileAccess.get_file_as_string("res://scripts/moving_boxes.gd")
	for id in ["box_push", "box_down"]:
		if moving.contains('SceneSounds.play("%s"' % id):
			ones[id] = true
	if FileAccess.get_file_as_string("res://scripts/first_evening.gd").contains('SceneSounds.play("cutlery"'):
		ones["cutlery"] = true
	for id in ones:
		check(not sounds._takes_of(id).is_empty(), "%s is there (%d)" % [id, sounds._takes_of(id).size()])
	for id in ["leaves", "grass", "stone", "wood"]:
		check(sounds._takes_of("step_" + id).size() >= 3, "steps on %s do not all sound the same" % id)
	for file in DirAccess.get_files_at(sounds.FOLDER):
		var id := file.get_basename()
		if not named.has(id) and not ones.has(id) and not ones.has(id.rstrip("0123456789").trim_suffix("_")):
			check(false, "%s is used" % id)
	for id in data.every:
		check(data.calls.values().any(func(list): return id in list), "%s has a place where it is heard" % id)
	# A flag that nothing in the game sets would never be heard.
	var game := ""
	for file in ["res://data/side_quests.json", "res://data/missions.json", "res://data/library.json"]:
		game += FileAccess.get_file_as_string(file)
	for file in DirAccess.get_files_at("res://scripts/"):
		if file.get_extension() == "gd":
			game += FileAccess.get_file_as_string("res://scripts/" + file)
	for flag in data.flags:
		# The study puts its flags together from the name of the thing (silas_study.gd): study_ and then the id.
		var made: bool = flag.begins_with("study_") and game.contains('_mark("study_" + id)') and game.contains('"%s"' % flag.trim_prefix("study_"))
		check(made or game.contains('"%s"' % flag), "the game knows %s (%s)" % [flag, data.flags[flag]])
	for part in ["loops", "night", "calls", "ground", "buildings"]:
		for id in data[part]:
			if not ResourceLoader.exists("res://scenes/%s.tscn" % id) and not ResourceLoader.exists("res://scenes/woodland/%s.tscn" % id):
				check(false, "%s is a scene" % id)

	print("From place to place")
	await _open("res://scenes/Riverbank.tscn")
	check(sounds.loops.has("stream") and sounds._players.has("stream") and sounds._players["stream"].bus == &"Sound", "the river is heard at the riverbank, on the sound volume")
	var before: int = sounds.count
	await _open("res://scenes/HomeFloor1.tscn")
	check(sounds.last == "door" and sounds.count == before + 1, "into the cottage: a door")
	before = sounds.count
	await _open("res://scenes/BedroomUpstairs.tscn")
	check(sounds.count == before, "up the stairs: none")
	await create_timer(2.0).timeout
	check(not sounds._players.has("stream"), "the river has faded away")
	await _open("res://scenes/Cafe.tscn")
	check(sounds.last == "chime", "a shop has its bell")

	print("Steps")
	await _open("res://scenes/TownSquare.tscn")
	before = sounds.count
	await create_timer(0.6).timeout
	check(sounds.count == before, "standing still is silent")
	for i in 100:
		current_scene.move_player(Vector2.LEFT if i < 50 else Vector2.RIGHT, 0.0)
		current_scene.set_physics_process(false)
		await physics_frame
	var steps: int = sounds.count - before
	check(sounds.last == "step_stone" and steps >= 3 and steps <= 7, "his steps are heard on the paving (%d)" % steps)

	print("The story")
	var silent: Array[String] = []
	for flag in data.flags:
		sounds.last = ""
		save.state.world_state[flag] = true
		await _frames(2)
		if sounds.last != data.flags[flag]:
			silent.append(flag)
	check(silent.is_empty(), "each of its moments has its sound (%d) %s" % [data.flags.size(), silent])
	_new_state()
	await _frames(3)
	save.state.world_state["mill_door"] = true
	await _frames(3)
	check(sounds.last == "lock", "a lock that opens is heard")
	before = sounds.count
	await _frames(5)
	check(sounds.count == before, "once")
	_new_state()
	save.state.world_state["camp_photo"] = true
	save.state.completed_missions = ["M01"]
	await _frames(5)
	check(sounds.count == before, "a save that is loaded is silent")
	save.state.completed_missions.append("M02")
	await _frames(5)
	check(root.get_node("/root/MenuSounds").last == "complete", "a mission that is done is heard")
	await _open("res://scenes/HomeFloor1.tscn")
	current_scene.nearby = {"id": "coco"}
	root.get_node("/root/HudEvents").dialogue_changed.emit(true)
	check(sounds.last in ["meow", "purr"], "Coco answers (%s)" % sounds.last)

	print("CHECK(S) FAILED: %d" % failures if failures > 0 else "All scene sound checks passed.")
	quit(1 if failures > 0 else 0)


func _new_state() -> void:
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)


func _open(path: String) -> void:
	change_scene_to_file(path)
	await create_timer(0.4).timeout


func _frames(n: int) -> void:
	for i in n:
		await process_frame
