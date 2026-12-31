extends SceneTree
## Checks the full-screen dialogue (SceneDialogue's stage, DialogueStage): every line, Amelia's own remarks while exploring
## too, plays on the stage with the room close up behind it, the speaker large on their side (Amelia right, others left), and the HUD out of the way. The
## stage stays up between speakers of one conversation, goes down when it ends, takes the night's tint, knows the zone
## Amelia stands in, and Hide and Skip work. Frame limits only. Run: Godot --headless --path . -s res://tests/dialogue_stage_test.gd

var failures: Array[String] = []
var save
var hud


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	hud = root.get_node("/root/Hud")
	var events = root.get_node("/root/HudEvents")
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	world["house_task"] = "done"
	world["talked_to"] = ["coco", "charlie"]
	save.state.cutscenes_viewed = ["CS-003"]
	var house = load("res://scenes/HomeFloor1.tscn").instantiate()
	root.add_child(house)
	current_scene = house
	await _frames(5)
	var talk = house.scene_dialogue
	var stage = talk.stage

	print("Amelia's own remark while exploring")
	talk.say("Amelia", ["The kitchen is spotless."])
	await _frames(3)
	check(stage.visible and stage.figure.visible and stage.side == "right", "plays full screen too, with Amelia on the right")
	check(talk._text_label.position.x < house.get_viewport().get_visible_rect().size.x * 0.3, "her words sit to the left of her")
	talk.advance()
	var gone := false
	for i in 20:
		if not stage.visible:
			gone = true
			break
		await create_timer(0.1).timeout
	check(gone, "and the stage goes down after her last line")

	print("Oliver's own remark, and what a thing says")
	for speaker in ["Oliver", ""]:
		talk.say(speaker, ["The rug is worn in a few places."])
		await _frames(3)
		check(talk.small and talk.is_open and not stage.visible and not events.dialogue_stage, "'%s': a small caption, with the game in view" % speaker)
		var box := Rect2(talk._caption.position, talk._caption.size)
		check(talk._caption.visible and not talk._skip_button.visible and box.position.y > 400.0 and Rect2(Vector2.ZERO, house.get_viewport().get_visible_rect().size).encloses(box), "in its box at the foot of the screen %s" % box)
		check(box.encloses(Rect2(talk._text_label.position, talk._text_label.size)), "with the words inside it")
		talk.advance()
		check(not talk.is_open and not talk.visible, "gone at the next press")
	talk.say("Oliver", ["The old bridge has lost its middle planks, and they have drifted down into the reeds by the bank. A long hook might reach them, or a rope could go through the rings."])
	await _frames(2)
	check(talk._text_label.get_line_count() <= 2 and talk._caption.position.y + talk._caption.size.y <= 540.0, "a long remark is read over pages")
	while talk.is_open:
		talk.advance()
	talk.conversation([["Oliver", "Look."], ["Amelia", "I see it."]])
	talk.say("Oliver", ["Look."])
	await _frames(2)
	check(not talk.small and stage.visible, "but when somebody answers him it is full screen from his first word")
	talk.advance()
	for i in 20:
		if stage.visible:
			await create_timer(0.1).timeout

	print("A moment of the story")
	talk.story_moment()
	talk.say("Oliver", [{"text": "Amelia? What was that noise?", "emotion": "surprised"}])
	await _frames(20)
	check(stage.visible, "plays on the stage")
	check(stage.backdrop.texture != null, "the room is behind them")
	check(stage.figure.visible and stage.side == "left", "Oliver stands large on the left")
	check(stage.figure.position.y + stage.figure.size.y >= house.get_viewport().get_visible_rect().size.y - 1.0, "his picture's bottom edge sits on the screen's bottom edge")
	check(events.dialogue_stage, "the HUD is told a conversation is on")
	check(not hud._corners.visible, "the HUD steps aside")
	check(talk._speaker_label.text == "Oliver" and talk._text_label.text.contains("noise"), "his name and his line show")

	print("The next speaker of the same conversation")
	house.scripted = true
	talk.advance()
	var stayed := true
	for i in 6:
		if not stage.visible:
			stayed = false
		await process_frame
	talk.say("Amelia", [{"text": "The radio. It switched itself on.", "emotion": "scared"}])
	await _frames(3)
	check(stayed and stage.visible, "the stage stays up between speakers, with no flicker")
	check(stage.figure.visible and stage.side == "right", "Amelia stands on the right")

	print("Night")
	var night := CanvasModulate.new()
	night.name = "NightTint"
	night.color = Color(0.3, 0.35, 0.5)
	house.add_child(night)
	await _frames(2)
	check(stage.backdrop.self_modulate.is_equal_approx(night.color), "the room behind them takes the night's tint")
	night.queue_free()

	print("Hide and Skip")
	talk._hide_words()
	check(not talk._text_label.visible and not stage.figure.visible, "Hide shows the room alone")
	talk.advance()
	check(talk.is_open and talk._text_label.visible, "the next tap brings the words back without moving on")
	talk.advance()
	await _frames(2)
	talk.say("Oliver", ["One.", "Two.", "Three.", "Four."])
	talk._skip_talk()
	var skipped := false
	for i in 120:
		if not talk.is_open:
			skipped = true
			break
		await process_frame
	check(skipped, "Skip runs through the rest of the lines")

	print("The conversation ends")
	house.scripted = false
	# The stage fades out over a quarter of a second, so this waits in real time, not frames.
	var down := false
	for i in 20:
		if not stage.visible:
			down = true
			break
		await create_timer(0.1).timeout
	check(down, "the stage goes down once the scene is no longer scripted")
	check(not events.dialogue_stage, "and the HUD comes back")
	await _frames(2)
	check(hud._corners.visible, "the HUD is shown again")

	print("Zones")
	house.player.position = Vector2(1100, 760)
	stage._host = house
	check(stage._zone("home_floor1") == "kitchen", "standing in the kitchen, the zone is the kitchen")
	check(_file(stage._painting()) == "home_kitchen", "and the kitchen's painting is behind the talk")
	house.player.position = Vector2(700, 420)
	check(_file(stage._painting()) == "home_living_room", "elsewhere downstairs it is the living room's")
	save.state.cutscenes_viewed = []
	check(_file(stage._painting()) == "home_living_room_empty", "before the furniture is there, it is the empty room")
	house.player.position = Vector2(1100, 760)
	check(_file(stage._painting()) == "home_kitchen_empty", "and in the kitchen the empty kitchen")
	save.state.cutscenes_viewed = ["CS-003"]

	print("Every painting in the list")
	var listed: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue_backdrops.json")).backdrops
	var odd: Array = []
	for entry in listed:
		var painting: Texture2D = load(entry.image) if ResourceLoader.exists(entry.image) else null
		if painting == null or absf(painting.get_width() / float(painting.get_height()) - 16.0 / 9.0) > 0.02:
			odd.append(entry.image)
	check(listed.size() > 40 and odd.is_empty(), "is there, and as wide as the screen %s" % [odd])

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## A painting's file name without its ending, or "".
func _file(painting: Texture2D) -> String:
	return painting.resource_path.get_file().get_basename() if painting != null else ""


func _frames(n: int) -> void:
	for i in n:
		await process_frame
