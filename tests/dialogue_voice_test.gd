extends SceneTree
## A recorded line: it is heard with its words, the speaker's mouth follows it, and it stops when the line is dismissed or skipped.

var _failed := 0


func _check(what: String, good: bool) -> void:
	print("  ok   " if good else "  FAIL ", what)
	if not good:
		_failed += 1


func _initialize() -> void:
	await process_frame
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var box = load("res://scripts/scene_dialogue.gd").new()
	layer.add_child(box)
	await process_frame
	await process_frame
	var line := {"text": "Welcome to Evervale! You must be Amelia and Oliver.", "emotion": "smile", "voice": "evelyn_welcome"}
	_check("the opening's first line has the recording", FileAccess.get_file_as_string("res://scripts/opening_sequence.gd").contains('"voice": "evelyn_welcome"'))
	box.say("Evelyn", [line, {"text": "This is your house now.", "emotion": "smile"}])
	_check("the recording plays when the line comes up", box._voice.playing and box._voice.stream.resource_path.ends_with("evelyn_welcome.mp3"))
	_check("on the Sound volume", box._voice.bus == &"Sound")
	_check("as long as its lip track", absf(box._voice.stream.get_length() - float(box._lips.seconds)) < 0.1)
	var faces := {}
	var began := Time.get_ticks_msec()
	while box._voice.playing and Time.get_ticks_msec() - began < 9000:
		await process_frame
		faces[box.stage.figure.texture.resource_path.get_file()] = true
	print("       faces: ", faces.keys())
	_check("the mouth opens and closes with it", ["talk_01.png", "talk_02.png", "talk_03.png", "talk_04.png"].all(func(f): return faces.has(f)))
	await process_frame
	_check("it ends by itself, and the line stays up", not box._voice.playing and box.is_open and Time.get_ticks_msec() - began < 8000)
	_check("then she smiles again", box.stage.figure.texture.resource_path.ends_with("smile.png"))
	box.advance()
	_check("a line without a recording is silent", box.is_open and not box._voice.playing)
	box.advance()
	box.say("Evelyn", [line])
	box.advance()
	_check("dismissing the line stops the voice", not box._voice.playing and not box.is_open)
	box.say("Evelyn", [{"text": "Hello.", "emotion": "smile"}, line, line])
	box._skip_talk()
	var heard := false
	while box.is_open:
		await process_frame
		heard = heard or box._voice.playing
	_check("Skip runs past it in silence", not heard)
	print("FAILED %d" % _failed if _failed else "all good")
	quit(1 if _failed else 0)
