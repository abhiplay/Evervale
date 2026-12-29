extends SceneTree
## Checks: Amelia's lines show her picture with the expression each line asks for, her mouth moves
## while a line is new, Evelyn has a picture, and a speaker without picture art (Charlie) gets none.
## Run: Godot --headless --path . -s res://tests/portrait_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var box = SceneDialogue.new()
	root.add_child(box)
	for i in 3:
		await process_frame

	print("Amelia")
	box.say("Amelia", [{"text": "Thank you, Evelyn.", "emotion": "smile"}, "Second line."])
	var figure = box.stage.figure
	check(figure.visible, "Amelia's portrait shows while she speaks")
	check(figure.texture != null, "the portrait has an image")
	check(figure.texture.resource_path.get_file() == "talk_02.png", "her talking expression shows when the line first appears")
	for i in 1500:
		await process_frame
		if box._talk_left <= 0.0:
			break
	check(figure.texture.resource_path.get_file() == "smile.png", "the expression stays on after the mouth stops")
	box.advance()
	check(box._text_label.text == "Second line.", "the next line replaces the first")
	box.advance()
	check(not box.is_open, "the box closes after its last line")

	print("Evelyn and a speaker with no art")
	box.say("Evelyn", ["Hello."])
	check(figure.visible, "Evelyn has a portrait")
	box.advance()
	box.say("Charlie", ["Woof."])
	check(box._speaker_label.text == "Charlie", "the speaker's name shows")
	check(not figure.visible, "a speaker with no portrait art shows no portrait")
	box.advance()

	print("Every speaker's set")
	var some := ["neutral", "smile", "happy", "laughing", "surprised", "thinking", "worried", "sad"]
	var town := some + ["talk_02", "gesture", "warm", "wince"]
	var lead := some + ["angry", "confused", "determined", "scared", "talk_01", "talk_02", "talk_03", "talk_04"]
	var sets := {"oliver": lead, "amelia": lead, "evelyn": lead, "henry": town, "rose": town, "elder_ashby": town, "townsman": town, "townswoman": town,
		"arthur": some, "silas": some, "hale_mother": ["neutral", "smile", "talk_02", "sad"], "hale_daughter": ["neutral", "smile", "talk_02", "worried"]}
	for who in sets:
		var size := Vector2.ZERO
		var whole := true
		for face in sets[who]:
			var path := "res://assets/portraits/%s/%s.png" % [who, face]
			var picture: Texture2D = load(path) if ResourceLoader.exists(path) else null
			if picture == null or picture.get_height() != 720 or (size != Vector2.ZERO and picture.get_size() != size):
				whole = false
				print("       ", path)
			else:
				size = picture.get_size()
		check(whole, "%s: %d faces of one size, so the head stays put" % [who, sets[who].size()])
	box.say("Amelia", ["Hello."])
	check(figure.flip_h, "Amelia, on the right, is turned to face the talk")
	box.advance()
	box.say("Oliver", ["Hello."])
	check(not figure.flip_h, "Oliver, on the left, is not")
	box.advance()

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
