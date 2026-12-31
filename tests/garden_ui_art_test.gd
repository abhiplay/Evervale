extends SceneTree
## Checks the garden quest's UI art: the three clues carry card pictures that load; the journal shows the selected clue's
## picture and the journal bars; Henry has a portrait (and the emotions of his quest lines); the destination marker uses
## the map pin texture. Run: Godot --headless --path . -s res://tests/garden_ui_art_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var data = root.get_node("/root/GameData")
	var hud = root.get_node("/root/Hud")
	save.start_new_game()

	print("Clue pictures")
	for id in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
		var path := str(data.clues[id].get("image", ""))
		check(path != "" and load(path) is Texture2D, "%s has a card picture that loads" % id)
	var journal = hud.journal
	save.add_clue("EV-CL-001")
	save.add_clue("EV-CL-003")
	journal.show_journal()
	check(journal._picture.visible and journal._picture.texture.resource_path.ends_with("clue_footprints.png"), "the selected clue shows its picture")
	journal._on_card("EV-CL-003")
	check(journal._picture.texture.resource_path.ends_with("clue_tree.png"), "another card shows its own picture")
	check(journal._cards[0]._dark.texture.resource_path.ends_with("journal_bar.png"), "list cards use the journal bar")
	check(journal._cards[1]._glow.texture.resource_path.ends_with("journal_bar_selected.png"), "the chosen card uses the selected bar")
	check(journal._cards[0]._glow.texture.resource_path.ends_with("journal_bar_hover.png"), "a card not chosen lights with the hover bar")
	data.clues["EV-CL-003"]["image"] = ""
	journal._select(journal._clue_ids.find("EV-CL-003"))
	check(not journal._picture.visible, "a clue with no image shows no picture")
	data.clues["EV-CL-003"]["image"] = "res://assets/items/clue_tree.png"
	journal.hide_journal()

	print("Henry")
	var box = SceneDialogue.new()
	root.add_child(box)
	for i in 3:
		await process_frame
	box.say("Henry", [{"text": "Hello there.", "emotion": "smile"}, "Plain line."])
	var figure = box.stage.figure
	check(figure.visible and figure.texture != null, "Henry's portrait shows while he speaks")
	box._talk_left = 0.0
	box._refresh_portrait()
	check(figure.texture.resource_path.get_file() == "smile.png", "his smile shows")
	box.advance()
	box._talk_left = 0.0
	box._refresh_portrait()
	check(figure.texture.resource_path.get_file() == "neutral.png", "a plain line shows his neutral face")
	box.advance()
	box.say("Henry", [{"text": "Hmm.", "emotion": "angry"}])
	box._talk_left = 0.0
	box._refresh_portrait()
	check(figure.texture.resource_path.get_file() == "neutral.png", "an expression he has no picture for falls back to neutral")
	box.advance()
	var emotions := []
	for person in JSON.parse_string(FileAccess.get_file_as_string("res://data/people.json")).people:
		if person.get("name", "") == "Henry" and person.get("speaker", "") == "Henry" and person.scene != "town_hall":
			for line in person.lines:
				emotions.append(line.get("emotion", "") if line is Dictionary else "")
	check(emotions.size() == 5 and emotions.has("thinking") and emotions.has("smile"), "Henry's quest and cafe lines carry emotions")

	print("Map pin")
	var marker = load("res://scripts/destination_marker.gd").new(Node2D.new(), false)
	root.add_child(marker)
	check(marker._pin != null and marker._pin.resource_path.ends_with("icon_map_pin.png"), "the marker uses the map pin picture")

	print("%d failure(s)" % failures.size())
	quit(1 if failures.size() > 0 else 0)
