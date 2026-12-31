extends SceneTree
## Checks the menu sounds (scripts/ui/menu_sounds.gd) with real keys: the pause menu opens and closes with a page, its buttons tap,
## a thing picked up is heard (but not one put back while a scene opens), moving the choice is softer, sliders tick, Esc in a section goes back, a save rings; the title menu has them too.
## Run: Godot --headless --path . -s res://tests/menu_sounds_test.gd

var failures := 0
var sounds


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _initialize() -> void:
	await process_frame
	sounds = root.get_node("/root/MenuSounds")
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://menu_sounds_test.json"
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	for id in sounds.ORDER:
		var player: AudioStreamPlayer = sounds._players[id]
		check(player.stream != null and player.bus == &"Sound" and player.stream.get_length() < 1.5, "%s is there (%.2f s), on the sound volume" % [id, player.stream.get_length()])
	check(sounds.process_mode == Node.PROCESS_MODE_ALWAYS, "they are heard while the game is paused")

	print("Picking things up")
	change_scene_to_file("res://scenes/ExteriorHome.tscn")
	while current_scene == null:
		await process_frame
	var heard: int = sounds.count
	save.add_item("watering_can")
	await _wait(0.3)
	check(sounds.count == heard, "a thing put back while the scene opens is silent")
	await _wait(0.5)
	save.add_item("watering_can")
	save.add_item("watering_can")
	await _wait(0.3)
	check(sounds.last == "pickup" and sounds.count == heard + 1, "things picked up together are heard once")
	save.remove_item("watering_can")
	await _wait(0.3)
	check(sounds.count == heard + 1, "giving something away is silent")

	print("The pause menu")
	var menu = root.get_node("/root/Hud").pause_menu
	var before: int = sounds.count
	await _wait(0.3)
	check(sounds.count == before, "walking about makes no menu sound")
	check(await _key(KEY_ESCAPE) == ["open"] and menu.is_open, "Esc opens it with one sound, the page")
	check(await _key(KEY_DOWN) == ["move"], "Down moves the choice")
	menu.nav["settings"].grab_focus()
	await _wait(0.3)
	check(await _key(KEY_ENTER) == ["click"] and menu.screen == "settings", "Enter on Settings taps")
	var slider: HSlider = menu._right.find_child("volume_slider_2", true, false)
	slider.grab_focus()
	await _wait(0.3)
	check(await _key(KEY_LEFT) == ["tick"], "a slider ticks")
	slider.value = 100
	await _wait(0.3)
	check(await _key(KEY_ESCAPE) == ["back"] and menu.screen == "root", "Esc goes back to the first page")
	check(await _key(KEY_ESCAPE) == ["close"] and not menu.is_open, "and then closes it")
	menu.open()
	await _wait(0.3)
	before = sounds.count
	menu._write_slot(1)
	await _wait(0.3)
	check(sounds.last == "save" and sounds.count == before + 1, "a save rings")
	menu.close()
	await _wait(0.3)

	print("The title menu")
	change_scene_to_file("res://scenes/StartScreen.tscn")
	await _wait(1.0)
	check(await _key(KEY_DOWN) == ["move"], "Down moves the choice")
	current_scene._on_pressed("settings")
	await _wait(0.4)
	current_scene._tabs.get_node("tab_audio").grab_focus()
	await _wait(0.3)
	check(await _key(KEY_ENTER) == ["click"], "Enter on a settings page taps")

	print("CHECK(S) FAILED: %d" % failures if failures > 0 else "All menu sound checks passed.")
	quit(1 if failures > 0 else 0)


## Presses a key and says which sounds were heard in the moment after.
func _key(code: Key) -> Array:
	var heard := []
	var before: int = sounds.count
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
	var until := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < until:
		await process_frame
		if sounds.count != before:
			before = sounds.count
			heard.append(sounds.last)
	if heard.size() != 1:
		print("    heard ", heard)
	return heard


func _wait(seconds: float) -> void:
	await create_timer(seconds, true).timeout
