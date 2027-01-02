extends SceneTree
## Checks the title screen's menu (docs/title_menu_reference.png): seven entries in order; Continue off without a save; Load Game
## shows the one real slot (thumbnail, chapter, place, day, date and time) or an empty-slot message, and Back and Esc close it;
## Settings has Audio, Graphics, Controls and Gameplay with the real options and walk speed works; Gallery shows an inviting empty
## state on a new game (nothing locked named or counted) and the pictures found after seeding, opens one larger and steps back;
## Credits reads data/credits.json (the people and the tools, and who recorded the sounds); Quit asks first and does not quit without a yes; the
## panels fit the window at 960x540, 1600x900 and a phone shape.
## Run: Godot --headless --path . -s res://tests/title_menu_test.gd

const SPOILERS := ["mara", "hollow", "witch"]
var failures: Array[String] = []
var quits := 0
var continues := 0


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _screen() -> Control:
	var screen: Control = load("res://scenes/StartScreen.tscn").instantiate()
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(960, 540)
	root.add_child(screen)
	return screen


func _esc(screen: Control) -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	screen._unhandled_input(event)


func _frames(n := 3) -> void:
	for i in n:
		await process_frame


func _has_spoiler(text: String) -> bool:
	for word in SPOILERS:
		if text.to_lower().contains(word):
			return true
	return false


func _all_text(node: Node) -> String:
	var out := ""
	for child in node.find_children("*", "Label", true, false):
		out += " " + (child as Label).text
	return out


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var events = root.get_node("/root/HudEvents")
	var files := DirAccess.open("user://")
	var save_file: String = save.save_path.get_file()
	if files.file_exists(save_file):
		files.remove(save_file)
	save.state = save.new_game_state()

	print("The list")
	var screen := _screen()
	await _frames()
	var keys: Array = screen._buttons.keys()
	check(keys == ["new_game", "continue", "load_game", "settings", "gallery", "credits", "quit"], "seven entries in the reference's order")
	var words: Array = []
	for key in keys:
		words.append(str(screen.LABELS[key]).to_upper())
	check(words == ["NEW GAME", "CONTINUE", "LOAD GAME", "SETTINGS", "GALLERY", "CREDITS", "QUIT"], "the words, in capitals, are those of the reference")
	check(screen._buttons["continue"].disabled and not screen._buttons["load_game"].disabled, "Continue is off without a save, Load Game is on")
	var ys: Array = []
	for key in keys:
		ys.append(screen._buttons[key].position.y)
	var sorted := ys.duplicate()
	sorted.sort()
	check(ys == sorted, "the entries run top to bottom in that order")
	check(root.gui_get_focus_owner() == screen._buttons["new_game"], "New Game has the keyboard to start with")
	check(screen._font != null and screen._font.base_font is SystemFont and (screen._font.base_font as SystemFont).font_names.size() > 3, "the words use a serif face with fallbacks")

	print("No box behind the list, room on its right")
	check(not screen.has_method("_draw_column") and not ("COLUMN_FILL" in screen.get_script().get_script_constant_map()), "nothing draws a dark column behind the list")
	check(str(screen.ART).ends_with("start_screen_clean.png"), "the picture used has the old baked buttons painted out")
	var clean: Image = (screen._art as Texture2D).get_image()
	var brightest := 0.0
	for y in range(350, 800, 3):
		for x in range(1300, 1620, 3):
			brightest = maxf(brightest, clean.get_pixel(x, y).get_luminance())
	check(brightest < 0.3, "the old buttons' area of the picture is plain dark forest (brightest %.2f)" % brightest)
	for window in [Vector2(960, 540), Vector2(1600, 900)]:
		screen.size = window
		await _frames()
		var art: Rect2 = screen._art_rect()
		var edge := 0.0
		var left := INF
		for key in screen._buttons:
			var b: Control = screen._buttons[key]
			check(b.get_rect().is_equal_approx(screen._plate(key, art)), "%s: the Button is exactly where its entry is drawn (%dx%d)" % [key, window.x, window.y])
			edge = maxf(edge, b.position.x + b.size.x * (screen.TEXT_CENTRE + screen.TEXT_WIDTH / 2.0))
			left = minf(left, b.position.x)
		var gap: float = (window.x - edge) / window.x
		check(gap >= 0.06 and gap <= 0.09, "empty space right of the words is %.1f %% of a %dx%d window (6-9 %%)" % [gap * 100.0, window.x, window.y])
		check(left > window.x * 0.5, "the list stays in the right half")
	screen.size = Vector2(960, 540)
	await _frames()

	print("Load Game with no save")
	for slot in range(1, 5):
		DirAccess.remove_absolute(save.slot_path(slot))
	screen._on_pressed("load_game")
	await _frames()
	check(screen._panel.visible and screen._panel_title.text.to_lower() == "load game", "Load Game opens its panel, titled on the plate")
	check(screen._body.find_children("slot_empty", "", true, false).size() == 5, "the autosave and the four slots say they are empty")
	check(screen._body.find_child("load_button_0", true, false).disabled, "there is nothing to load")
	check(not screen._buttons["new_game"].visible, "the list is out of reach while the panel is open")
	check(not screen._tabs.visible, "Load Game has no column of tabs")
	check(root.gui_get_focus_owner() == screen._panel_back, "Back has the keyboard")
	_esc(screen)
	await _frames()
	check(not screen._panel.visible and screen._buttons["load_game"].has_focus(), "Esc closes the panel and returns to the entry")

	print("Load Game with a save")
	save.state = save.new_game_state()
	save.state.current_location = "town_square"
	save.state.day = 4
	save.save_game()
	screen.queue_free()
	await _frames()
	screen = _screen()
	await _frames()
	check(not screen._buttons["continue"].disabled, "Continue is on once there is a save")
	screen._on_pressed("load_game")
	await _frames()
	var body: Control = screen._body
	check(body.find_child("slot_picture", true, false) != null, "the slot has its thumbnail")
	check(str(body.find_child("slot_place", true, false).text).begins_with("Chapter"), "the save names the chapter and the place")
	check("Day 4" in str(body.find_child("slot_title", true, false).text), "and the day")
	check(str(body.find_child("slot_time", true, false).text).length() > 8, "the slot shows the date and time")
	check(not body.find_child("load_button_0", true, false).disabled and body.find_child("load_button_1", true, false).disabled, "Load is on for the autosave, off for an empty slot")
	check(body.find_children("save_card*", "", true, false).size() == 5, "the autosave and four slots")
	save.state.day = 2
	save.save_slot(3)
	save.state.day = 4
	save.save_game()
	screen._fill_panel()
	await _frames()
	body.find_child("load_button_3", true, false).pressed.emit()
	await _frames()
	check(screen._confirm.visible and "Load slot 3?" in _all_text(screen._confirm) and "Day 2" in _all_text(screen._confirm) and int(save.state.day) == 4, "loading a slot asks first when the autosave holds something else")
	_esc(screen)
	await _frames()
	check(not screen._confirm.visible and screen._panel.visible and int(save.read_slot(0).day) == 4, "Esc goes back to the list, nothing replaced")
	DirAccess.remove_absolute(save.slot_path(3))
	screen._panel_back.pressed.emit()
	check(not screen._panel.visible, "Back closes the panel")

	print("Continue card")
	screen.continue_action = func(): continues += 1
	screen._on_pressed("continue")
	await _frames()
	check(screen._confirm.visible and screen._confirm_kind == "continue" and continues == 0, "Continue shows its card first and has not continued")
	check(screen._confirm.title_label.text == "CONTINUE", "the card's plate says Continue")
	var card_text := _all_text(screen._confirm)
	check("Continue from your last save?" in card_text, "the card asks the question")
	check(screen._confirm.find_child("continue_picture", true, false) != null, "the card shows the save's picture")
	check(str(screen._confirm.find_child("continue_chapter", true, false).text).begins_with("Chapter"), "the card names the chapter")
	check("Day 4" in str(screen._confirm.find_child("continue_place", true, false).text), "the card shows the place and day")
	check(str(screen._confirm.find_child("continue_time", true, false).text).length() > 8, "the card shows the date and time of the save")
	check(not _has_spoiler(card_text), "the card names nothing it should not")
	check(screen._confirm_cancel.text == "CANCEL" and screen._confirm_yes.text == "CONTINUE", "Cancel and Continue buttons")
	check(root.gui_get_focus_owner() == screen._confirm_yes, "Continue has the keyboard")
	_esc(screen)
	await _frames()
	check(not screen._confirm.visible and continues == 0 and screen._buttons["continue"].has_focus(), "Esc cancels and goes back to the entry")
	screen._on_pressed("continue")
	screen._confirm_cancel.pressed.emit()
	check(continues == 0 and not screen._confirm.visible, "Cancel does not continue")
	screen._on_pressed("continue")
	screen._confirm_yes.pressed.emit()
	check(continues == 1 and not screen._confirm.visible, "Continue on the card continues")

	print("New Game card (over a save)")
	screen._on_pressed("new_game")
	await _frames()
	check(screen._confirm.visible and screen._confirm_kind == "new_game", "New Game asks first when there is a save")
	check(screen._confirm.title_label.text == "NEW GAME" and screen._confirm.find_child("card_picture", true, false) != null, "the card has its plate and a picture")
	check("Begin a new life in Evervale?" in _all_text(screen._confirm) and "replaced" in str(screen._confirm.find_child("card_note", true, false).text), "it asks the question and still warns that the save is replaced")
	check(not _has_spoiler(_all_text(screen._confirm)), "the card names nothing it should not")
	check(screen._confirm_cancel.text == "BACK" and screen._confirm_yes.text == "BEGIN" and root.gui_get_focus_owner() == screen._confirm_cancel, "Back and Begin, Back has the keyboard")
	_esc(screen)
	await _frames()
	check(not screen._confirm.visible, "Esc closes it without starting")

	print("Settings")
	var volume_before := AudioServer.get_bus_volume_db(0)
	var mute_before := AudioServer.is_bus_mute(0)
	screen._on_pressed("settings")
	await _frames()
	check(screen._tabs.visible and screen._tabs.get_child_count() == 4, "Settings has four pages in its column of tabs")
	var tab_names: Array = screen._tabs.get_children().map(func(t): return str(t.name))
	check(tab_names == ["tab_gameplay", "tab_audio", "tab_graphics", "tab_controls"], "Gameplay, Audio, Display, Controls, in the reference's order")
	var tab_words: Array = screen._tabs.get_children().map(func(t): return str(t.text))
	check(tab_words == ["Gameplay", "Audio", "Display", "Controls"], "the tabs say Gameplay, Audio, Display and Controls")
	check(screen._panel_title.text == "SETTINGS" and screen._body.find_child("hub_name", true, false) != null, "the hub is titled Settings and describes a page")
	check(not screen._panel_reset.visible and not screen._panel_apply.visible, "the hub has no Reset or Apply")
	check(str(screen._body.find_child("hub_name", true, false).text) == "Gameplay", "the hub starts on Gameplay")
	screen._tabs.get_node("tab_audio").grab_focus()
	await _frames()
	check(str(screen._body.find_child("hub_name", true, false).text) == "Audio", "choosing a tab in the hub describes it")
	screen._on_settings_tab("audio")
	await _frames()
	check(screen._panel_title.text == "AUDIO" and screen._panel_reset.visible and screen._panel_apply.visible, "Audio opens, with Reset and Apply")
	check(screen._body.find_child("volume_slider", true, false) != null, "Audio: the master volume slider")
	var slider: HSlider = screen._body.find_child("volume_slider", true, false)
	slider.value = 50
	check(absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.5) < 0.02, "the slider changes the real volume")
	check(str(screen._body.find_child("volume_label", true, false).text) == "50%", "and shows its percentage")
	screen._panel_reset.pressed.emit()
	await _frames()
	check(absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 1.0) < 0.02 and not AudioServer.is_bus_mute(0), "Reset puts the volume back to full")
	check(str(screen._body.find_child("volume_label", true, false).text) == "100%", "and the page shows it")
	screen._body.find_child("volume_slider", true, false).value = 35
	screen._panel_apply.pressed.emit()
	await _frames()
	check(screen._settings_tab == "" and screen._panel.visible and absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.35) < 0.02, "Apply keeps the setting and returns to the hub")
	screen._on_settings_tab("graphics")
	await _frames()
	check(screen._panel_title.text == "DISPLAY", "the Display page is titled Display")
	check(screen._body.find_child("fullscreen", true, false) != null and screen._body.find_child("vsync", true, false) != null, "Display: the mode and Vertical sync")
	check(screen._body.find_child("window_sizes", true, false).options.size() >= 1, "Display: window sizes")
	check(screen._body.find_child("brightness", true, false) == null, "there is no Brightness (the game has none)")
	var vsync_switch: Button = screen._body.find_child("vsync", true, false)
	var vsync_was := vsync_switch.button_pressed
	vsync_switch.button_pressed = not vsync_was
	check(str(screen._body.find_child("vsync_state", true, false).text) == ("On" if not vsync_was else "Off"), "the VSync switch shows On or Off")
	vsync_switch.button_pressed = vsync_was
	screen._on_settings_tab("controls")
	await _frames()
	check("Journal" in _all_text(screen._body) and "Interact, confirm" in _all_text(screen._body), "Controls: the keys of the game")
	check(not screen._panel_reset.visible and not screen._panel_apply.visible, "Controls only lists keys: no Reset or Apply")
	screen._on_settings_tab("gameplay")
	await _frames()
	check(screen._body.find_child("walk_speeds", true, false) != null, "Gameplay: walk speed")
	var walk_before: String = events.walk_speed
	screen._body.find_child("walk_speeds", true, false).choose(1)
	check(events.walk_speed == "fast", "choosing Fast sets the real walk speed")
	screen._panel_reset.pressed.emit()
	await _frames()
	check(events.walk_speed == "normal", "Reset puts the walk speed back to Normal")
	events.set_walk_speed(walk_before)
	AudioServer.set_bus_volume_db(0, volume_before)
	AudioServer.set_bus_mute(0, mute_before)
	_esc(screen)
	await _frames()
	check(screen._panel.visible and screen._settings_tab == "", "Esc steps back from a page to the hub")
	_esc(screen)
	await _frames()
	check(not screen._panel.visible, "and again out of Settings")

	print("Gallery on a new game")
	save.state = save.new_game_state()
	screen._on_pressed("gallery")
	await _frames()
	check(screen._body.find_child("gallery_empty", true, false) != null and screen._body.find_child("gallery_grid", true, false) == null, "an empty gallery shows an invitation, no grid")
	check(not _has_spoiler(_all_text(screen._panel)), "the empty gallery names nothing it should not")
	check(screen._body.find_children("tile_*", "", true, false).is_empty() and not screen._pager.visible, "no locked picture is listed or counted, and there is no pager")
	var gallery_tabs: Array = screen._tabs.get_children().map(func(t): return str(t.text))
	check(gallery_tabs == ["Illustrations", "Cutscenes"], "the gallery's tabs are the two kinds the game has")
	_esc(screen)
	await _frames()

	print("Gallery with finds")
	save.discover_evidence("EV-CL-004")
	save.discover_evidence("EV-PH-01")
	save.state.collected_clues.append("EV-CL-001")
	save.state.cutscenes_viewed = ["CS-001"]
	screen._on_pressed("gallery")
	await _frames()
	var tiles: Array = screen._body.find_children("tile_*", "", true, false)
	var ids: Array = tiles.map(func(t): return str(t.name))
	check(ids.has("tile_EV-PH-01") and ids.has("tile_EV-CL-004") and ids.has("tile_EV-CL-001"), "the photograph and clues found are in the Illustrations grid")
	check(tiles.size() == 3, "and nothing else there (%d tiles)" % tiles.size())
	check(screen._body.find_child("gallery_grid", true, false).get_child_count() == 9, "the grid is a page of nine, the rest dim empty frames")
	check(screen._pager.visible and screen._pager_label.text == "1 / 1", "the pager reads 1 / 1")
	check(not _has_spoiler(_all_text(screen._panel)), "the grid names nothing it should not")
	screen._on_gallery_tab("cutscenes")
	await _frames()
	var scenes: Array = screen._body.find_children("tile_*", "", true, false).map(func(t): return str(t.name))
	check(scenes == ["tile_CS-001"], "the cutscene seen is on the Cutscenes tab")
	screen._on_gallery_tab("illustrations")
	await _frames()
	screen._body.find_child("tile_EV-PH-01", true, false).pressed.emit()
	await _frames()
	check(screen._body.find_child("viewer_picture", true, false) != null and "Hale" in str(screen._body.find_child("viewer_title", true, false).text), "a tile opens its picture larger")
	check(screen._panel_back.text == "BACK TO GALLERY", "Back says where it goes")
	_esc(screen)
	await _frames()
	check(screen._panel.visible and screen._body.find_child("gallery_grid", true, false) != null, "Esc steps back from the picture to the grid")
	_esc(screen)
	await _frames()
	check(not screen._panel.visible, "and again out of the gallery")

	print("Gallery pages")
	var panels = load("res://scripts/ui/title_panels.gd")
	check(panels.gallery_pages(0) == 1 and panels.gallery_pages(9) == 1 and panels.gallery_pages(10) == 2 and panels.gallery_pages(27) == 3, "nine pictures to a page")

	print("Credits")
	var data: Dictionary = load("res://scripts/ui/title_panels.gd").credits_data()
	check(str(data.title) == "Evervale" and data.sections.size() == 10, "data/credits.json has Evervale and ten sections")
	var headings: Array = data.sections.map(func(s): return str(s.heading))
	check(headings == ["Created by", "Story and game design", "Code", "Characters, places and items", "Music", "Sound", "Voices", "Field recordings", "Engine", "Thank you"], "the sections are those asked for")
	screen._on_pressed("credits")
	await _frames()
	var text := _all_text(screen._body)
	check("EVERVALE" in text and "Godot 4.7" in text and not "Licensed sprites" in text, "the page shows what the file says")
	check(not "(add names)" in text and "Joseph Sardin" in text, "nothing is left to fill in, and the recordists are named")
	check(not _has_spoiler(text), "no spoilers in the credits")
	_esc(screen)
	await _frames()

	print("Quit")
	screen.quit_action = func(): quits += 1
	screen._on_pressed("quit")
	await _frames()
	check(screen._confirm.visible and screen._confirm_kind == "quit" and quits == 0, "Quit asks first and has not quit")
	check(screen._confirm.title_label.text == "QUIT GAME" and "Are you sure you want to quit?" in _all_text(screen._confirm) and "Any unsaved progress will be lost." in _all_text(screen._confirm), "the Quit Game card says what the reference says")
	check(screen._confirm.crest == "power", "the card has the power crest")
	check(screen._confirm_cancel.text == "CANCEL" and screen._confirm_yes.text == "QUIT", "Cancel and Quit buttons")
	check(root.gui_get_focus_owner() == screen._confirm_cancel, "Cancel has the keyboard")
	_esc(screen)
	await _frames()
	check(not screen._confirm.visible and quits == 0, "Esc cancels without quitting")
	screen._on_pressed("quit")
	screen._confirm_cancel.pressed.emit()
	check(quits == 0 and not screen._confirm.visible, "Cancel does not quit")
	screen._on_pressed("quit")
	screen._confirm_yes.pressed.emit()
	check(quits == 1, "a yes quits")

	print("Look")
	var style = load("res://scripts/ui/title_style.gd")
	check(style.PANEL_FILL.to_html(false) == "180f0b" and style.GOLD.to_html(false) == "e2ab57" and style.GOLD_BRIGHT.to_html(false) == "fcc986", "the palette constants are the colours sampled from the reference")
	var face: FontVariation = style.font()
	check(face.base_font is SystemFont and (face.base_font as SystemFont).font_names[0] == "Gabriola", "panel words use the Gabriola-first face")
	screen._on_pressed("settings")
	await _frames()
	check(screen._panel_title.get_theme_font("font") == style.font(2) and screen._tabs.get_child(0).get_theme_font("font") == style.font(1), "the plate and the tabs use that face")
	screen._close_panel()
	check(str(screen.BUTTONS.keys()) == str(["new_game", "continue", "load_game", "settings", "gallery", "credits", "quit"]) and not screen.SHOW_ICONS, "the main list is untouched: words only, no icons")

	print("Fit")
	for window in [Vector2(960, 540), Vector2(1600, 900), Vector2(390, 844)]:
		screen.size = window
		await _frames()
		for key in ["load_game", "settings", "gallery", "credits"]:
			screen._on_pressed(key)
			await _frames()
			var rect: Rect2 = screen._panel.get_rect()
			check(Rect2(Vector2.ZERO, window).encloses(rect), "the %s panel fits a %dx%d window" % [key, window.x, window.y])
			if key == "settings":
				for tab in ["gameplay", "audio", "graphics", "controls"]:
					screen._on_settings_tab(tab)
					await _frames()
					check(Rect2(Vector2.ZERO, window).encloses(screen._panel.get_rect()), "the %s page fits a %dx%d window" % [tab, window.x, window.y])
			screen._close_panel()
		for kind in ["new_game", "continue", "quit"]:
			screen._ask(kind)
			await _frames()
			check(Rect2(Vector2.ZERO, window).encloses(screen._confirm.get_rect()), "the %s card fits a %dx%d window" % [kind, window.x, window.y])
			screen._hide_confirm()
		var inside := true
		for key in screen._buttons:
			if not Rect2(Vector2.ZERO, window).encloses(screen._buttons[key].get_rect()):
				inside = false
		check(inside, "every entry is inside a %dx%d window" % [window.x, window.y])

	screen.queue_free()
	if files.file_exists(save_file):
		files.remove(save_file)
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
