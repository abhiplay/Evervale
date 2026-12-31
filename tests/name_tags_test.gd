extends SceneTree
## Checks the names over people (NameTags): everyone drawn has theirs, it shows only while Oliver is near and the scene is quiet, two
## names never overlap, it keeps its size on the screen, and no name gives the story away.
## Run: Godot --headless --path . -s res://tests/name_tags_test.gd

const SCENES := ["TownSquare", "Cafe", "Bookstore", "Florist", "Emporium", "LibraryMainHall", "LakeSW", "Farm", "College", "Neighbourhood"]
const SECRET := ["mara", "witch", "unremembered", "hollow", "daughter"]

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_name_tags.json"
	var seen := 0
	for place in SCENES:
		if not ResourceLoader.exists("res://scenes/%s.tscn" % place):
			check(false, place + " exists")
			continue
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.world_state["house_task"] = "done"
		save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-003"]
		var scene = load("res://scenes/%s.tscn" % place).instantiate()
		root.add_child(scene)
		for i in 5:
			await process_frame
		scene.scripted = false
		scene.set_physics_process(false)
		var names = scene.find_child("NameTags", true, false)
		for person in scene.find_children("Person_*", "Node2D", true, false):
			check(names.tags.has(person), "%s: %s has a name" % [place, person.name])
		for figure in names.tags:
			seen += 1
			var label: Label = names.tags[figure].label
			for word in SECRET:
				if label.text.to_lower().contains(word):
					check(false, "%s gives nothing away" % label.text)
			scene.player.global_position = figure.global_position + Vector2(20, 20)
			names._process(1.0)
			check(label.visible and label.text != "", "%s: \"%s\" shows when Oliver is near" % [place, label.text])
			var on_screen: float = label.get_theme_font_size("font_size") * label.scale.y * scene.camera.zoom.y
			check(absf(on_screen - 15.0) < 0.1, "and is %d pixels high on the screen" % roundi(on_screen))
			check(label.position.y + label.size.y * label.scale.y < names.to_local(figure.global_position).y - 20.0, "and is above the figure")
			var shown: Array = names.tags.values().filter(func(t): return t.label.visible)
			var clear := true
			for a in shown:
				for b in shown:
					if a != b and Rect2(a.label.position, a.label.size * a.label.scale).intersects(Rect2(b.label.position, b.label.size * b.label.scale)):
						clear = false
			check(clear, "and lies over no other name")
			scene.scene_dialogue.is_open = true
			names._process(1.0)
			check(not label.visible, "and goes while someone is talking")
			scene.scene_dialogue.is_open = false
			scene.player.global_position = figure.global_position + Vector2(0, 5000)
			names._process(1.0)
			check(not label.visible, "and when he walks away")
		scene.queue_free()
		await process_frame
	check(seen >= 11, "%d names looked at" % seen)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
