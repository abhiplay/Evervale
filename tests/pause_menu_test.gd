extends SceneTree
## Checks the pause and navigation menu: Esc opens it over free play (tree paused, input held); the root shows the pinned
## photograph and the current objective with its count; choosing a section drills down (the root's left page hides, the
## section's heading, sub-items and Back show, the first sub-item gold) and the right page shows the chosen sub-item; Back and
## Esc go back to the root with the keyboard on the section's button, and Esc at the root resumes; the keys walk the lists; Esc
## does nothing while the journal, the inventory or a dialogue owns input, or on the title screen; Resume and the close cross;
## Save writes the save file; Load and Leave Game ask before they act; the pages show real data and honest empty states; the
## world map zooms and pans; Read and Open hand over to the HUD (menu closed, game unpaused); nothing names what the player has
## not found; every word is legible; the tree is never left paused.
## Run: Godot --headless --path . -s res://tests/pause_menu_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var events = root.get_node("/root/HudEvents")
	var hud = root.get_node("/root/Hud")
	check(str(save.save_path) == str(save.TEST_SAVE_PATH), "the test runs on the test save (precondition)")
	save.start_new_game()
	var stand_in := Node.new()
	root.add_child(stand_in)
	current_scene = stand_in
	await process_frame
	var menu = hud.pause_menu
	var volume_before := AudioServer.get_bus_volume_db(0)

	print("Built")
	check(menu != null and not menu.visible and not menu.is_open, "the HUD owns a pause menu, closed at first")
	check(menu.process_mode == Node.PROCESS_MODE_ALWAYS and menu.get_parent().process_mode == Node.PROCESS_MODE_ALWAYS, "the menu and its layer keep running while paused")
	check(menu.nav.keys() == ["resume", "journal", "inventory", "map", "game", "settings", "leave"], "the left page has the seven buttons in order")
	check(not paused and not events.screen_open, "the game is running")

	print("Opening")
	check(hud._corners.visible, "the HUD corners are up (precondition)")
	root.push_input(_esc())
	await process_frame
	check(menu.is_open and menu.visible, "Esc opens the menu")
	check(paused and events.screen_open, "the tree is paused and the game's input is held")
	check(menu.screen == "root" and menu._root_group.visible and not menu._section_group.visible, "it opens on the root, its left page shown")
	var frame := _find_picture(menu)
	check(frame != null and frame.texture != null and frame.texture.get_size() == Vector2(1498, 1050), "the frame picture is the background, at its own size")
	await process_frame
	check(root.gui_get_focus_owner() == menu.nav["resume"], "Resume has the keyboard focus")
	root.push_input(_esc())
	await process_frame
	check(not menu.is_open and not paused and not events.screen_open, "Esc at the root resumes and frees the game")

	root.push_input(_right_click())
	await process_frame
	check(menu.is_open and paused, "a right click opens the menu too")
	menu.nav["settings"].pressed.emit()
	root.push_input(_right_click())
	await process_frame
	check(menu.is_open and menu.screen == "root", "in a section it goes back")
	root.push_input(_right_click())
	await process_frame
	check(not menu.is_open and not paused, "and at the root it resumes")
	events.dialogue_stage = true
	await process_frame
	root.push_input(_right_click())
	await process_frame
	check(not menu.is_open, "it is ignored during a dialogue")
	events.dialogue_stage = false
	await process_frame

	print("Layout")
	menu.open()
	menu._layout(Vector2(960, 540))
	var s: float = menu._stage.scale.x
	check(is_equal_approx(s, 540.0 / 1050.0) and is_equal_approx(menu._stage.scale.y, s), "the frame is fitted into 960x540 keeping its shape")
	var on_screen: Vector2 = menu._stage.size * s
	check(absf(on_screen.x - 770.0) < 2.0 and absf(on_screen.y - 540.0) < 1.0, "it is about 770x540")
	check(absf(menu._stage.position.x - (960.0 - on_screen.x) / 2.0) < 0.5, "and centred")
	menu._layout(Vector2(1920, 1080))
	check(is_equal_approx(menu._stage.scale.x, 1080.0 / 1050.0), "a bigger window scales it up")
	menu._fit()
	menu.close()
	var fresh = load("res://scripts/ui/pause_menu.gd").new()
	root.add_child(fresh)
	await process_frame
	check(root.get_visible_rect().size == Vector2(960, 540), "the viewport is the native 960x540 (precondition)")
	check(absf(fresh._stage.scale.x - 0.514) < 0.001, "a menu that was never resized is already fitted: scale ~0.514 (built: %s)" % str(fresh._stage.scale))
	fresh.free()

	print("Root page")
	events.objective_changed.emit("Gather wildflowers", "0 of 3 kinds picked. Look for the marked flowers in the Forest.", false)
	menu.open()
	var front: Control = menu._right.find_child("photo_front", true, false)
	var art: TextureRect = front.find_children("*", "TextureRect", true, false)[0] if front != null else null
	check(art != null and art.texture != null and not is_zero_approx(front.rotation), "a photograph of the place is pinned, slightly turned")
	check(menu._right.find_child("photo_back", true, false) != null and menu._right.find_child("paper_clip", true, false) != null and menu._right.find_child("lavender", true, false) != null, "with a second print behind, a paper clip and a lavender sprig")
	check(_title_text(menu._right.find_child("objective_heading", true, false)) == "Current Objective", "a Current Objective heading with flourishes")
	check(_texts(menu._right).has("Gather wildflowers   (0/3)"), "the objective row carries its count (0/3)")
	check(_lowest(menu) <= menu.CONTENT_BOTTOM + 0.01, "nothing on the root page reaches the lighthouse drawing (%s)" % str(_lowest(menu)))
	var nav_game: Button = menu.nav["game"]
	var text_w := nav_game.get_theme_font("font").get_string_size(nav_game.text, HORIZONTAL_ALIGNMENT_LEFT, -1, nav_game.get_theme_font_size("font_size")).x
	check((nav_game.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_left + text_w <= nav_game.size.x - 48.0, "the longest root label clears its chevron")
	events.objective_cleared.emit()
	menu.select_screen("root")
	check(menu._right.find_child("empty", true, false) != null, "and an empty state when there is no objective")
	menu.close()

	print("Drill-down")
	menu.open()
	await process_frame
	var left_before: Array = menu.nav.values().map(func(b): return b.get_instance_id())
	for id in ["journal", "inventory", "map", "game", "settings", "leave"]:
		menu.nav[id].pressed.emit()
		await process_frame
		var defs: Array = menu.SECTIONS[id].subs
		check(menu.screen == id and menu.tab == defs[0][0] and menu.is_open, "%s opens its section on %s" % [id, defs[0][0]])
		check(not menu._root_group.visible and menu._section_group.visible, "the root's left page is replaced (%s)" % id)
		check(menu.subs.keys() == defs.map(func(d): return d[0]), "its sub-items are listed in order (%s)" % id)
		check(str(menu._section_group.find_child("section_title", true, false).text) == menu.SECTIONS[id].label, "its heading names it (%s)" % id)
		check(menu.subs[defs[0][0]].get_meta("selected") and not menu.subs[defs[-1][0]].get_meta("selected"), "the first sub-item is the gold one (%s)" % id)
		check(menu.back_button != null and menu.back_button.is_visible_in_tree(), "a Back control at the foot (%s)" % id)
		check(root.gui_get_focus_owner() == menu.subs[defs[0][0]], "the keyboard is on the first sub-item (%s)" % id)
		check((menu._section_group.find_child("compass", true, false) != null) == (id == "map"), "a compass rose under the Map's sub-items only (%s)" % id)
		for def in defs:
			menu.subs[def[0]].pressed.emit()
			check(menu.tab == def[0] and menu.subs[def[0]].get_meta("selected"), "%s/%s is chosen and gold" % [id, def[0]])
			check(_lowest(menu) <= menu.CONTENT_BOTTOM + 0.01, "the page ends above the drawing (%s/%s, %s)" % [id, def[0], str(_lowest(menu))])
			var expected: String = {"audio": "Audio Settings", "menu": "", "exit": "", "world": "", "all": "", "key": "", "documents": "", "clues": "", "personal": ""}.get(def[0], def[1])
			if expected != "":
				check(_title_text(menu._right.find_child("title", true, false)) == expected, "the right page is titled %s" % expected)
		check(menu.nav.values().map(func(b): return b.get_instance_id()) == left_before, "the root's buttons are kept, not rebuilt (%s)" % id)
		menu.back_button.pressed.emit()
		await process_frame
		check(menu.screen == "root" and menu._root_group.visible and not menu._section_group.visible, "Back returns to the root (%s)" % id)
		check(root.gui_get_focus_owner() == menu.nav[id], "with the keyboard on %s" % id)
	menu.nav["settings"].pressed.emit()
	root.push_input(_esc())
	await process_frame
	await process_frame
	check(menu.screen == "root" and menu.is_open and paused, "Esc in a section goes back to the root, not out")
	check(root.gui_get_focus_owner() == menu.nav["settings"], "focus returns to the button it came from")
	root.push_input(_esc())
	await process_frame
	check(not menu.is_open and not paused and not events.screen_open, "a second Esc resumes")
	check(not hud.journal.visible and not hud.inventory.visible, "no other screen was opened by Esc")

	print("Keyboard")
	menu.open()
	menu.nav["journal"].pressed.emit()
	await process_frame
	var story_b: Button = menu.subs["story"]
	check(story_b.get_node(story_b.focus_neighbor_bottom) == menu.subs["missions"], "Down walks the sub-items")
	check(menu.subs["notes"].get_node(menu.subs["notes"].focus_neighbor_bottom) == menu.back_button, "and reaches Back last")
	menu.subs["missions"].pressed.emit()
	var first: Control = menu._first_right_control()
	check(first != null and menu.subs["missions"].get_node(menu.subs["missions"].focus_neighbor_right) == first and menu.subs["missions"].get_node(menu.subs["missions"].focus_next) == first, "Right and Tab go into the right page")
	check(first.get_node(first.focus_neighbor_left) == menu.subs["missions"] and first.get_node(first.focus_previous) == menu.subs["missions"], "Left and Shift+Tab come back to the chosen sub-item")
	var loop: Array = menu._right_controls()
	var tab_ok := loop.size() >= 2
	for i in loop.size() - 1:
		tab_ok = tab_ok and loop[i].get_node(loop[i].focus_next) == loop[i + 1] and loop[i + 1].get_node(loop[i + 1].focus_previous) == loop[i]
	check(tab_ok, "Tab and Shift+Tab walk the page's controls in order (%d)" % loop.size())
	check(loop.back().get_node(loop.back().focus_next) == menu.subs["missions"] and menu.subs["missions"].get_node(menu.subs["missions"].focus_previous) == loop.back(), "Tab after the last control comes back to the chosen sub-item, and Shift+Tab from it goes to the last")
	var cross_buttons: Array = menu._stage.find_child("close_cross", false, false).find_children("*", "BaseButton", true, false)
	check(not cross_buttons.is_empty() and cross_buttons.all(func(b): return b.focus_mode == Control.FOCUS_NONE), "the close cross is never reached by the keyboard")
	menu.subs["missions"].grab_focus()
	root.push_input(_tab(true))
	await process_frame
	check(root.gui_get_focus_owner() != null and root.gui_get_focus_owner().name == "view_completed", "a real Shift+Tab from the chosen sub-item goes to the page's last control (%s)" % str(root.gui_get_focus_owner().name if root.gui_get_focus_owner() else "none"))
	root.push_input(_tab(true))
	await process_frame
	check(root.gui_get_focus_owner() != null and root.gui_get_focus_owner().name == "view_active", "and the next Shift+Tab steps back to the one before it")
	root.push_input(_tab(false))
	await process_frame
	root.push_input(_tab(false))
	await process_frame
	check(root.gui_get_focus_owner() == menu.subs["missions"], "a real Tab from the last control comes back to the chosen sub-item")
	menu.subs["story"].pressed.emit()
	check(menu.subs["story"].get_node(menu.subs["story"].focus_next) == menu.subs["missions"], "a page with nothing to reach: Tab walks the left list")
	menu.close()

	print("Journal (a new game)")
	menu.open()
	menu.nav["journal"].pressed.emit()
	var sketch: Control = menu._right.find_child("story_sketch", true, false)
	check(sketch != null and sketch.size.x >= 200 and sketch.get_signal_connection_list("draw").size() > 0, "Story shows a drawn pencil sketch of a house")
	check(str(menu._right.find_child("chapter_name", true, false).text) == "The Arrival", "and the chapter's name")
	var active_story: Label = menu._right.find_child("story_active", true, false)
	check(active_story != null and active_story.text.begins_with("Oliver and Amelia have just arrived in Evervale"), "and where the story stands now, in the player's words")
	var story_words := "\n".join(PackedStringArray(_texts(menu._right)))
	check(not story_words.contains("learn movement") and not story_words.contains("map navigation") and not story_words.contains("establish early"), "no designer's notes on the Story page")
	menu.select_tab("missions")
	check(menu._right.find_child("view_active", true, false) != null and menu._right.find_child("view_completed", true, false) != null, "Missions has the Active and Completed toggles")
	check(str(menu._right.find_child("mission_title", true, false).text) == "A New Beginning", "Active names the mission under way")
	menu._right.find_child("view_completed", true, false).pressed.emit()
	await process_frame
	check(menu.mission_view == "completed" and menu._right.find_child("empty", true, false) != null, "Completed is honestly empty in a new game")
	menu._right.find_child("view_active", true, false).pressed.emit()
	await process_frame
	menu.select_tab("discoveries")
	check(menu._right.find_child("empty", true, false) != null, "no clues: an empty state")
	save.add_clue("EV-CL-001")
	menu.select_tab("discoveries")
	check(_texts(menu._right).has(root.get_node("/root/GameData").clues["EV-CL-001"]["title"]), "a collected clue is listed")
	menu.select_tab("notes")
	check(menu._right.find_child("empty", true, false) != null, "Notes says so honestly")
	menu.close()

	print("Inventory")
	save.add_item("letter_arthur")
	save.add_item("letter_arthur")
	menu.open()
	menu.nav["inventory"].pressed.emit()
	var grid: GridContainer = menu._right.find_child("item_grid", true, false)
	check(grid != null and grid.columns == 3 and grid.get_child_count() >= 12 and grid.get_child_count() % 3 == 0, "a grid of square slots, three across (%d)" % (grid.get_child_count() if grid else 0))
	check(menu._right.find_child("item_flashlight", true, false) != null and menu._right.find_child("empty_slot_11", true, false) != null, "the flashlight has a slot, and the rest are empty squares")
	var letter_slot: Node = menu._right.find_child("item_letter_arthur", true, false)
	var badge: Node = letter_slot.find_child("count_badge", true, false) if letter_slot else null
	check(badge != null and _texts(badge).has("2") and menu._right.find_child("item_flashlight", true, false).find_child("count_badge", true, false) == null, "a count badge only where there is more than one")
	check(str(menu._right.find_child("item_name", true, false).text) == "Flashlight", "the first item's detail shows")
	menu.select_tab("documents")
	check(menu._right.find_child("item_letter_arthur", true, false) != null and menu._right.find_child("item_flashlight", true, false) == null, "Documents filters")
	check(str(menu._right.find_child("item_count", true, false).text) == "You have 2.", "the detail says how many")
	var read_b: Button = menu._right.find_child("read_button", true, false)
	check(read_b != null and read_b.text == "Read" and not menu._right.find_child("detail_scroll", true, false).is_ancestor_of(read_b), "a document has Read, under the words and outside their scroll")
	menu.select_tab("key")
	check(menu._right.find_child("item_detail", true, false).find_child("empty", true, false) != null, "Key Items is empty and says so")
	save.add_item("key_strange")
	save.add_item("pocket_watch")
	save.add_item("doll_rag")
	menu.select_tab("all")
	menu.select_item("flashlight")
	await process_frame
	check(menu.selected_item == "flashlight", "the first item is chosen (precondition)")
	var slot_names: Array = menu._right.find_child("item_grid", true, false).get_children().filter(func(c): return c is Button).map(func(c): return str(c.name))
	var third: Button = menu._right.find_child(slot_names[2], true, false)
	third.grab_focus()
	await process_frame
	check(menu.selected_item == slot_names[2].trim_prefix("item_") and third.get_meta("selected"), "the keyboard moving onto a slot chooses it, and the detail follows (%s)" % menu.selected_item)
	check(root.gui_get_focus_owner() == third, "and the slot keeps the keyboard")
	var action: Button = menu._right.find_child("read_button", true, false)
	if action == null:
		action = menu._right.find_child("open_button", true, false)
	check(action != null and third.get_node(third.focus_neighbor_right) == action, "Right from the grid's last column goes to the detail's button")
	check(action != null and action.get_node(action.focus_neighbor_left) == third, "and Left comes back to the chosen slot")
	menu.select_item("key_strange")
	check(str(menu._right.find_child("read_button", true, false).text) == "View", "an object that is looked at says View, not Read")
	for id in ["key_strange", "pocket_watch", "doll_rag"]:
		save.remove_item(id)
	save.remove_item("letter_arthur")
	menu.close()

	print("Map")
	menu.open()
	menu.nav["map"].pressed.emit()
	var view: Control = menu._right.find_child("map_view", true, false)
	var picture: Control = menu._right.find_child("map_picture", true, false)
	check(view != null and picture != null and (picture as TextureRect).texture != null, "World Map shows the town map in a frame")
	check(menu._right.find_child("open_world_map", true, false) == null, "no travel button where the game has no road onto the map")
	var width_before: float = picture.size.x
	check(menu._right.find_child("zoom_out", true, false).disabled, "it cannot zoom out past the whole map")
	check(picture.size.x <= view.size.x + 1.0 and picture.size.y <= view.size.y + 1.0 and picture.size.x >= view.size.x - 2.0, "at the least zoom the whole map shows in its frame (%s in %s)" % [str(picture.size), str(view.size)])
	menu._right.find_child("zoom_in", true, false).pressed.emit()
	check(menu.map_zoom > 1.0 and picture.size.x > width_before, "+ zooms in (%s)" % str(picture.size.x))
	var centre_before: Vector2 = menu.map_center
	var right_key := InputEventKey.new()
	right_key.keycode = KEY_RIGHT
	right_key.pressed = true
	view.gui_input.emit(right_key)
	check(menu.map_center.x > centre_before.x, "the arrow keys pan it")
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(40, 0)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	var centre_mid: Vector2 = menu.map_center
	view.gui_input.emit(drag)
	check(menu.map_center.x < centre_mid.x, "and dragging pans it")
	menu._right.find_child("zoom_out", true, false).pressed.emit()
	check(is_equal_approx(menu.map_zoom, 1.0) and is_equal_approx(picture.size.x, width_before), "- zooms back out")
	menu.select_tab("area")
	check(menu._right.find_child("map_note", true, false) != null and menu._right.find_child("plan_drawing", true, false) == null, "Area Map says honestly that there is none outdoors")
	var visits: Dictionary = save.state.world_state
	var visits_before = visits.get("visited_scenes", []).duplicate()
	visits["visited_scenes"] = visits_before + ["library_reception", "cafe"]
	menu.select_tab("area")
	var area_words := "\n".join(PackedStringArray(_texts(menu._right)))
	check(area_words.contains("Evervale Library:  Reception") and not area_words.contains("Restricted Section") and not area_words.contains("Balcony"), "outdoors, only the rooms entered are named (%s)" % area_words.replace("\n", " | "))
	check(_texts(menu._right).has("Café") and not area_words.contains("Café:  Café"), "a one-room building is named once")
	menu.select_screen("journal")
	menu.select_tab("discoveries")
	check(_texts(menu._right).has("Café") and _texts(menu._right).has("Library"), "Discoveries lists the buildings entered among the places")
	visits["visited_scenes"] = visits_before
	menu.close()
	var scene_calls: Array = []
	menu.scene_action = func(path: String): scene_calls.append(path)
	menu.load_action = menu.scene_action
	var outdoor := _scene_with("town_square", "res://scenes/TownSquare.tscn", true)
	current_scene = outdoor
	menu.open()
	menu.nav["map"].pressed.emit()
	var travel: Button = menu._right.find_child("open_world_map", true, false)
	check(travel != null, "World Map offers travel from a place with a road onto the map")
	travel.pressed.emit()
	check(scene_calls == ["res://scenes/WorldMap.tscn"] and not paused and not menu.is_open, "it closes the menu and opens the world map scene")
	var inside := _scene_with("home_floor1", "res://scenes/HomeFloor1.tscn", true)
	current_scene = inside
	menu.open()
	menu.nav["map"].pressed.emit()
	check(menu._right.find_child("open_world_map", true, false) == null, "but not from inside a building")
	menu.close()
	current_scene = stand_in
	outdoor.free()
	inside.free()

	print("Game management")
	menu.open()
	menu.nav["game"].pressed.emit()
	_clear_saves(save)
	menu.select_tab("save")
	check(_texts(menu._right).count("Empty") == 4 and menu._right.find_children("save_card*", "", true, false).size() == 4, "Save Game shows four slots, empty at first")
	save.state.day = 7
	menu._right.find_child("save_button_2", true, false).pressed.emit()
	check(FileAccess.file_exists(save.save_path) and menu._status.begins_with("Saved in slot 2 at "), "Save writes the main save (%s)" % menu._status)
	var written = JSON.parse_string(FileAccess.get_file_as_string(save.slot_path(2)))
	check(typeof(written) == TYPE_DICTIONARY and int(written.get("day", 0)) == 7, "with the current state")
	var card_words := "\n".join(PackedStringArray(_texts(menu._right.find_child("save_card_2", true, false))))
	check(card_words.contains("Ch. 1") and card_words.contains("Day 7") and menu._right.find_child("slot_picture", true, false) != null, "the slot card shows the chapter, the place and day, and a picture")
	check(_texts(menu._right).count("Empty") == 3 and not FileAccess.file_exists(save.slot_path(1)), "the other three stay empty")
	save.state.day = 9
	save.save_game()
	check(int(save.read_slot(2).day) == 7 and int(save.read_slot(0).day) == 9, "the game saving by itself leaves the slot alone")
	menu._right.find_child("save_button_2", true, false).pressed.emit()
	check(menu.confirming == "replace" and int(save.read_slot(2).day) == 7 and "\n".join(PackedStringArray(_texts(menu._right))).contains("Day 7"), "a slot in use asks before it is saved over, and says what it holds")
	root.push_input(_right_click())
	await process_frame
	await process_frame
	check(menu.is_open and menu.confirming == "" and int(save.read_slot(2).day) == 7 and root.gui_get_focus_owner().name == "save_button_2", "a right click cancels it, and nothing is saved")
	menu._right.find_child("save_button_2", true, false).pressed.emit()
	menu._right.find_child("confirm_button", true, false).pressed.emit()
	check(int(save.read_slot(2).day) == 9 and menu.tab == "save", "Replace saves over it")
	save.state.day = 7
	menu._right.find_child("save_button_4", true, false).pressed.emit()
	check(int(save.read_slot(4).day) == 7 and int(save.read_slot(2).day) == 9, "each slot keeps its own game")
	save.state.day = 7
	save.save_game()
	menu.subs["load"].pressed.emit()
	check(menu._right.find_children("save_card*", "", true, false).size() == 5 and _texts(menu._right.find_child("save_card_0", true, false))[0].begins_with("Autosave"), "Load Game shows the autosave and the four slots")
	check(not menu._right.find_child("load_button_0", true, false).disabled and menu._right.find_child("load_button_1", true, false).disabled, "Load is on for a save, off for an empty slot")
	menu._right.find_child("load_button_0", true, false).pressed.emit()
	check(menu.confirming == "load" and scene_calls.size() == 1 and menu._right.find_child("question_card", true, false) != null, "Load asks first, on a question card, and does nothing yet")
	root.push_input(_esc())
	await process_frame
	await process_frame
	check(menu.confirming == "" and menu.screen == "game" and root.gui_get_focus_owner() != null and root.gui_get_focus_owner().name == "load_button_0", "Esc cancels the question and puts the keyboard back on Load")
	menu._right.find_child("load_button_0", true, false).pressed.emit()
	save.state.day = 99
	menu._right.find_child("confirm_button", true, false).pressed.emit()
	check(int(save.state.day) == 7 and scene_calls.back() == "res://scenes/ExteriorHome.tscn" and not paused, "the yes loads the save and enters the game")
	menu.open()
	menu.nav["game"].pressed.emit()
	menu.subs["load"].pressed.emit()
	menu._right.find_child("load_button_2", true, false).pressed.emit()
	menu._right.find_child("confirm_button", true, false).pressed.emit()
	check(int(save.state.day) == 9 and int(save.read_slot(0).day) == 9 and int(save.read_slot(4).day) == 7, "loading slot 2 brings back its game, and Continue goes on from it")
	_clear_saves(save)
	save.save_game()

	print("Leave game")
	menu.open()
	var quits: Array = []
	menu.quit_action = func(): quits.append(true)
	menu.nav["leave"].pressed.emit()
	check(menu.tab == "menu" and "\n".join(PackedStringArray(_texts(menu._right))).contains("Return to Main Menu?"), "Main Menu asks its question at once")
	menu.subs["exit"].pressed.emit()
	check("\n".join(PackedStringArray(_texts(menu._right))).contains("Exit Evervale?") and quits.is_empty(), "Exit Game asks and does not quit")
	menu._right.find_child("cancel_button", true, false).pressed.emit()
	check(menu.screen == "root" and menu.is_open and quits.is_empty(), "Cancel goes back without quitting")
	menu.nav["leave"].pressed.emit()
	menu.subs["exit"].pressed.emit()
	menu._right.find_child("confirm_button", true, false).pressed.emit()
	check(quits.size() == 1, "Exit quits")
	menu.subs["menu"].pressed.emit()
	scene_calls.clear()
	save.state.day = 8
	menu._right.find_child("confirm_button", true, false).pressed.emit()
	var saved_after = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
	check(scene_calls == ["res://scenes/StartScreen.tscn"] and int(saved_after.get("day", 0)) == 8, "Main Menu saves, then goes to the title screen")
	check(not paused and not events.screen_open and not menu.is_open, "and the tree is free")

	print("Settings")
	menu.open()
	menu.nav["settings"].pressed.emit()
	var sliders: Array = menu._right.find_children("volume_slider*", "HSlider", true, false)
	check(sliders.size() == AudioServer.bus_count, "one volume row for each audio bus the game has (%d)" % AudioServer.bus_count)
	var slider: HSlider = menu._right.find_child("volume_slider", true, false)
	var real_cfg := ProjectSettings.globalize_path(menu.SETTINGS_PATH)
	var real_cfg_before := FileAccess.get_file_as_bytes(real_cfg) if FileAccess.file_exists(real_cfg) else PackedByteArray()
	slider.value = 50
	check(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.1 and str(menu._right.find_child("volume_label", true, false).text) == "50%", "the gold slider sets the master volume and shows the percentage")
	check(not menu._persisting(), "on the test save the menu keeps no settings file")
	var test_cfg := "user://evervale_test_settings.cfg"
	menu.settings_path = test_cfg
	menu.persist_settings = true
	slider.value = 40
	var kept := ConfigFile.new()
	check(kept.load(test_cfg) == OK and absf(float(kept.get_value("audio", "master", 0.0)) - 0.4) < 0.01, "a test can point the settings at a file of its own, which is written")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_cfg))
	menu.settings_path = menu.SETTINGS_PATH
	menu.persist_settings = null
	check(str(save.save_path) == str(save.TEST_SAVE_PATH), "and the save in use was never changed for it")
	check((FileAccess.get_file_as_bytes(real_cfg) if FileAccess.file_exists(real_cfg) else PackedByteArray()) == real_cfg_before, "the player's own settings file is untouched")
	var track: StyleBoxFlat = slider.get_theme_stylebox("slider")
	var knob_w: float = slider.get_theme_icon("grabber").get_width()
	check(is_equal_approx(-track.expand_margin_left * 2.0, knob_w) and is_equal_approx(track.expand_margin_left, track.expand_margin_right), "the drawn track is inset by half a knob at each end, where the slider's values run")
	menu.subs["graphics"].pressed.emit()
	check(menu._right.find_child("fullscreen", true, false) != null and menu._right.find_child("vsync", true, false) != null and menu._right.find_child("window_sizes", true, false) != null, "Graphics has fullscreen, vertical sync and the window sizes")
	menu.subs["controls"].pressed.emit()
	check(_texts(menu._right).has("Interact, confirm"), "Controls lists the keys")
	menu.subs["gameplay"].pressed.emit()
	check(_texts(menu._right).has("How to play") and menu._right.find_child("empty", true, false) == null, "Gameplay shows how to play, not switches that do nothing")
	await _walk_speed(menu, hud)
	menu.close()

	await _mid_game(menu, save, events, hud, stand_in)
	AudioServer.set_bus_volume_db(0, volume_before)
	AudioServer.set_bus_mute(0, false)

	print("Resume and close")
	menu.open()
	menu.nav["resume"].pressed.emit()
	check(not menu.is_open and not paused and not events.screen_open, "the Resume button closes it")
	menu.open()
	var cross = _find_class(menu._stage, "CloseCross")
	cross.pressed.emit()
	check(not menu.is_open and not paused, "the close cross closes it")

	print("Not over other screens")
	hud.journal.show_journal()
	root.push_input(_esc())
	await process_frame
	check(not hud.journal.visible and not menu.is_open and not paused, "Esc closes the journal and does not also open the menu")
	check(not events.screen_open, "and the input is free")
	root.push_input(_esc())
	await process_frame
	check(menu.is_open, "the next Esc opens the menu")
	menu.close()
	hud.inventory.show_inventory()
	root.push_input(_esc())
	await process_frame
	check(not hud.inventory.visible and not menu.is_open, "Esc closes the inventory, not the menu")
	events.screen_open = true
	hud._unhandled_input(_esc())
	check(not menu.is_open, "Esc is ignored while another screen holds the input")
	events.screen_open = false
	events.dialogue_stage = true
	await process_frame
	hud._unhandled_input(_esc())
	check(not menu.is_open and not paused, "Esc is ignored during a dialogue")
	events.dialogue_stage = false
	events.dialogue_changed.emit(true)
	hud._unhandled_input(_esc())
	check(not menu.is_open, "Esc is ignored while a talk box is up")
	events.dialogue_changed.emit(false)
	hud.puzzle_screen.visible = true
	hud._unhandled_input(_esc())
	check(not menu.is_open, "Esc is ignored while the puzzle is shown")
	hud.puzzle_screen.visible = false
	stand_in.scene_file_path = "res://scenes/StartScreen.tscn"
	await process_frame
	root.push_input(_esc())
	await process_frame
	check(not hud._corners.visible and not menu.is_open and not paused, "Esc does nothing on the title screen")
	stand_in.scene_file_path = ""
	await process_frame
	hud._unhandled_input(_esc())
	check(menu.is_open, "back in play it opens again (precondition for the last checks)")
	menu.close()

	print("Tree is never left paused")
	menu.open()
	menu._exit_tree()
	check(not paused and not events.screen_open, "leaving the tree while open frees the game")
	check(menu.open(), "it opens again afterwards")
	menu.close()
	check(not paused and not events.screen_open and not menu.is_open, "ends free")

	print("%d failure(s)" % failures.size())
	quit(1 if failures.size() > 0 else 0)


## A game part-way through A Name from the Past: three missions of the garden and the shed done, three clues, the elder and
## Rose heard, the noticeboard read, a favour done, trust earned. The Gardening journal clue and the Hale photograph are NOT
## found yet, and the later steps of the mission are not reached. The box is still closed, and the letter it holds is not yet
## carried (opening it then gives one letter, not two).
func _seed_mid_game(save) -> void:
	save.state = save.new_game_state()
	var w: Dictionary = save.state.world_state
	w["opening_stage"] = "done"
	w["house_task"] = "done"
	w["talked_to"] = ["coco", "charlie", "henry_collins", "rose_west"]
	w["visited_scenes"] = ["cafe", "home_floor1"]
	w["cafe_welcome_done"] = true
	w["boxes_moved"] = true
	w["first_night_done"] = true
	w["garden_asked"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	for key in ["garden_plot_watered", "garden_quest_given", "henry_shed_told", "garden_flowers_done", "garden_decorated",
			"shed_can_returned", "shed_journal_read", "shed_photo_seen", "shed_flower_seen", "elder_spoken", "memory_rose_heard",
			"board_read", "fav_message_given", "favour_fav_message_done", "fav_poster_given"]:
		w[key] = true
	for clue in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
		save.state.collected_clues.append(clue)
		save.state.evidence[clue] = {"status": "discovered", "points": [], "hints": 0}
	save.state.character_trust = {"henry_collins": 5, "amelia_bennett": 15}
	save.state.discovered_locations = ["home", "town_square", "greenhouse", "forest"]
	save.state.current_location = "town_square"
	save.state.day = 3
	save.state.inventory = {"flashlight": 1, "hidden_box": 1, "seed_packet_old": 1}
	load("res://scripts/mission_tracker.gd").update()


## Every word on every page of the menu: the root, each section's left page, and each sub-item (Missions both ways).
func _all_words(menu) -> String:
	var words: Array = []
	menu.select_screen("root")
	words.append_array(_texts(menu._stage))
	for id in menu.SECTIONS:
		menu.select_screen(id)
		words.append_array(_texts(menu._section_group))
		for def in menu.SECTIONS[id].subs:
			menu.select_tab(def[0])
			words.append_array(_texts(menu._right))
			if def[0] == "missions":
				menu.mission_view = "completed"
				menu._rebuild_right()
				words.append_array(_texts(menu._right))
				menu.mission_view = "active"
	return "\n".join(PackedStringArray(words))


func _small_words(node: Node) -> Array:
	var out: Array = []
	if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
		var size: int = (node as Control).get_theme_font_size("font_size")
		if size < 26 and str((node as Control).get("text")) != "":
			out.append("%s(%d)" % [str(node.get("text")).left(20), size])
	for child in node.get_children():
		out.append_array(_small_words(child))
	return out


func _mid_game(menu, save, events, hud, stand_in) -> void:
	print("Mid-game content")
	_seed_mid_game(save)
	var tracker = load("res://scripts/mission_tracker.gd")
	check(tracker.active_mission() == "EV-MQ-004", "the seeded game is on A Name from the Past (precondition)")
	tracker.show_objective()
	menu.open()
	var root_words := "\n".join(PackedStringArray(_texts(menu._right)))
	check(root_words.contains("Learn what the village remembers   (1/2)"), "the root shows the step on now with its count")
	check(not root_words.contains("Step ") and not root_words.contains(" of 5"), "and no count of the steps still to come")

	print("Mid-game journal")
	menu.nav["journal"].pressed.emit()
	var story := "\n".join(PackedStringArray(_texts(menu._right)))
	check(story.contains(str(root.get_node("/root/GameData").missions["EV-MQ-003"].journal_update)), "Story tells the completed missions in the journal's words")
	check(story.contains("everyone had a story to tell") and not story.contains("learn movement"), "and the first missions in the player's words, not the designers' notes")
	check(menu._right.find_child("story_active", true, false) != null, "and the one under way")
	menu.subs["missions"].pressed.emit()
	var active: Node = menu._right.find_child("active_list", true, false)
	var active_words := "\n".join(PackedStringArray(_texts(active))) if active else ""
	check(str(menu._right.find_child("mission_title", true, false).text) == "A Name from the Past", "Missions names the mission under way")
	check(active_words.contains("Ask the elder about the Hales") and active_words.contains("Look at the village noticeboard"), "the steps already done are listed, ticked")
	check(_texts(menu._right.find_child("current_step", true, false)).has("Learn what the village remembers   (1/2)"), "the step on now is gold, with its count")
	check(not active_words.contains("Learn where Arthur's cabin was"), "a step not reached is not named")
	menu.select_missions("completed")
	await process_frame
	check(_texts(menu._right).has("First Steps") and _texts(menu._right).has("The Forgotten Shed"), "Completed lists the missions done")
	menu.mission_view = "active"
	menu.subs["discoveries"].pressed.emit()
	var clue_row: Node = menu._right.find_child("found_EV-CL-001", true, false)
	var clue_art: TextureRect = clue_row.find_children("*", "TextureRect", true, false)[0] if clue_row != null else null
	check(clue_art != null and clue_art.texture != null, "a clue shows its card picture")
	check(menu._right.find_child("places", true, false) != null and _texts(menu._right).has("Community Garden"), "the places discovered are listed")
	menu.subs["notes"].pressed.emit()
	var notes := "\n".join(PackedStringArray(_texts(menu._right)))
	check(notes.contains("Rose") and notes.contains("Trust +5") and notes.contains("Amelia") and notes.contains("Trust +15"), "Notes: the people met, with trust as the game's own number")
	check(notes.contains("The Hales? Arthur, the botanist"), "Notes: what Rose remembers")
	check(notes.contains("plot in the Hales' name"), "Notes: the noticeboard's rumours")
	check(notes.contains("A note for Rose") and notes.contains("The lost-cat poster") and not notes.contains("The flickering lamp"), "Notes: favours asked, not the one not asked")
	menu.close()

	print("No spoilers")
	menu.open()
	var everything := _all_words(menu)
	for banned in ["Mara", "Witch", "the Hollow", "Hollow", "Unremembered", "Silas", "Evelyn Hale", "Gardening journal", "The Hale family in the garden", "Signs on the Trail", "Learn where Arthur's cabin was", "The flickering lamp", "Silas Lab", "Resources"]:
		check(not everything.contains(banned), "nothing shows \"%s\"" % banned)
	check(not everything.contains(" of 4 clues") and not everything.contains("clues to find") and not everything.contains("Step "), "no totals of things still to find")
	var small: Array = []
	for id in ["root"] + menu.SECTIONS.keys():
		menu.select_screen(id)
		small.append_array(_small_words(menu._stage))
		for def in menu.SECTIONS.get(id, {}).get("subs", []):
			menu.select_tab(def[0])
			small.append_array(_small_words(menu._right))
	check(small.is_empty(), "every word on every page is at least 26 frame px (13 px at 960x540) %s" % str(small))
	menu.close()

	print("Inventory hand-offs")
	menu.open()
	menu.nav["inventory"].pressed.emit()
	check(menu._right.find_child("item_hidden_box", true, false) != null and menu._right.find_child("item_detail", true, false) != null, "slots and a detail column")
	menu.select_item("seed_packet_old")
	await process_frame
	check(menu.selected_item == "seed_packet_old" and str(menu._right.find_child("item_name", true, false).text) == "Old seed packet", "choosing a slot shows it (%s)" % str(menu._right.find_child("item_name", true, false).text))
	check(menu._right.find_child("item_seed_packet_old", true, false).get_meta("selected"), "and marks the slot")
	check(not str(menu._right.find_child("item_description", true, false).text).to_lower().contains("placeholder"), "a developer's note in a description is not shown")
	menu.select_item("hidden_box")
	await process_frame
	menu._right.find_child("open_button", true, false).pressed.emit()
	check(not menu.is_open and not paused and not save.state.inventory.has("hidden_box") and save.state.inventory.has("doll_rag"), "Open closes the menu, unpauses, and the HUD opens the box")
	check(int(save.state.inventory.get("letter_arthur", 0)) == 1, "the box gives one letter: no double count")
	check(not events.screen_open, "nothing holds the input after the box is opened")
	menu.open()
	menu.nav["inventory"].pressed.emit()
	menu.select_item("letter_arthur")
	await process_frame
	check(menu._right.find_child("item_letter_arthur", true, false).find_child("count_badge", true, false) == null, "a single letter has no count badge")
	menu._right.find_child("read_button", true, false).pressed.emit()
	check(not menu.is_open and not paused and events.screen_open and hud.viewer.visible, "Read closes the menu, unpauses, and the viewer holds the input")
	hud.viewer.close()
	await process_frame
	check(not events.screen_open and not hud.viewer.visible, "closing the viewer frees the game")
	save.discover_evidence("EV-PH-01")
	menu.open()
	menu.nav["journal"].pressed.emit()
	menu.subs["discoveries"].pressed.emit()
	var view: Button = menu._right.find_child("view_EV-PH-01", true, false)
	check(view != null, "a found photograph has View")
	view.pressed.emit()
	check(not menu.is_open and not paused and hud.viewer.visible and events.screen_open, "View closes the menu and opens the photo viewer")
	hud.viewer.close()
	await process_frame
	check(not events.screen_open, "closing it frees the game")

	print("Mid-game map")
	var indoor := _scene_with("home_floor1", "res://scenes/HomeFloor1.tscn", false)
	current_scene = indoor
	menu.open()
	menu.nav["map"].pressed.emit()
	var marks: Node = menu._right.find_child("map_marks", true, false)
	var points: Array = marks.get_meta("marks", []) if marks != null else []
	check(points.filter(func(mk): return mk.kind == "here").size() == 1 and points.size() >= 3, "the world map marks the places known and one 'you are here' (%d marks)" % points.size())
	check(str(menu._right.find_child("map_here", true, false).text) == "You are here: Home", "and says where, by the same name as the mark (%s)" % str(menu._right.find_child("map_here", true, false).text))
	menu.subs["area"].pressed.emit()
	check(menu._right.find_child("plan_drawing", true, false) != null and _texts(menu._right).has("Ground floor  (you are here)"), "Area Map draws the plan, the room marked")
	menu.close()
	current_scene = stand_in
	indoor.free()

	print("Mid-game save and leave")
	save.save_game()
	menu.open()
	menu.nav["game"].pressed.emit()
	menu.subs["load"].pressed.emit()
	var slot_words := "\n".join(PackedStringArray(_texts(menu._right.find_child("save_card_0", true, false))))
	check(slot_words.contains("Town Square") and slot_words.contains("Day 3"), "the slot card shows where and the day (%s)" % slot_words.replace("\n", " | "))
	save.state.day = 12
	menu.subs["load"].pressed.emit()
	var card_words := "\n".join(PackedStringArray(_texts(menu._right.find_child("save_card_0", true, false))))
	check(card_words.contains("Day 3") and not card_words.contains("Day 12"), "Load shows the save on disk, not the game now")
	save.state.day = 3
	save.state.collected_clues.append("EV-CL-004")
	menu.back_button.pressed.emit()
	menu.nav["leave"].pressed.emit()
	menu.subs["exit"].pressed.emit()
	check(str(menu._right.find_child("since_save", true, false).text).contains("1 clue found"), "Exit says what is not saved yet (%s)" % str(menu._right.find_child("since_save", true, false).text))
	save.save_game()
	menu.subs["menu"].pressed.emit()
	menu.subs["exit"].pressed.emit()
	check(str(menu._right.find_child("since_save", true, false).text).contains("Nothing new"), "after a save, nothing would be lost")
	menu.close()
	check(not paused and not events.screen_open, "the game is free after the mid-game checks")


## A stand-in scene with an id, a file path, and (when `gate`) a road onto the world map.
func _scene_with(id: String, path: String, gate: bool) -> Node:
	var node := Node2D.new()
	var script := GDScript.new()
	script.source_code = "extends Node2D\nvar SCENE_ID := \"%s\"\nvar GATE_RECT := Rect2(%s)\nvar transitioning := false\nvar locked := false\n" % [id, "0, 0, 10, 10" if gate else "0, 0, 0, 0"]
	script.reload()
	node.set_script(script)
	root.add_child(node)
	node.scene_file_path = path
	return node


## The lowest point any control of the right page reaches, in the page's pixels.
func _lowest(menu) -> float:
	var low := 0.0
	for child in menu._right.get_children():
		if child is Control:
			var c: Control = child
			var top := c.position.y
			if not is_zero_approx(c.rotation):
				continue
			low = maxf(low, top + c.size.y)
	return low


func _title_text(holder: Node) -> String:
	var label: Node = holder.find_child("title_label", true, false) if holder != null else null
	return str(label.text) if label != null else ""


## Settings, Gameplay: the Walk speed pills (Normal, Fast, Sonic).
func _walk_speed(menu, hud) -> void:
	print("Walk speed")
	var events = root.get_node("/root/HudEvents")
	var pills := {}
	for id in ["normal", "fast", "sonic"]:
		pills[id] = menu._right.find_child("walk_" + id, true, false)
	check(pills.values().all(func(b): return b is Button), "Gameplay has the three walk speed pills: Normal, Fast, Sonic")
	check([pills.normal.text, pills.fast.text, pills.sonic.text] == ["Normal", "Fast", "Sonic"], "labelled Normal, Fast, Sonic")
	check(events.walk_speed == "normal" and events.walk_multiplier() == 1.0, "the default is Normal, which is exactly 1.0")
	check(pills.normal.get_meta("selected") and not pills.fast.get_meta("selected") and not pills.sonic.get_meta("selected"), "Normal shows as the gold pill")
	check(pills.normal.get_theme_stylebox("normal") != pills.fast.get_theme_stylebox("normal"), "and the others look different (dark)")
	await process_frame
	var scroll: ScrollContainer = menu._right.find_child("scroll", true, false)
	var column: Control = menu._right.find_child("column", true, false)
	check(scroll != null and column.size.y <= scroll.size.y + 0.5 and scroll.position.y + scroll.size.y <= menu.CONTENT_BOTTOM + 0.5, "the page, tips and all, fits above the lighthouse drawing without scrolling (%.0f of %.0f)" % [column.size.y, scroll.size.y])
	var test_cfg := "user://evervale_test_settings.cfg"
	menu.settings_path = test_cfg
	menu.persist_settings = true
	var multipliers := {"fast": 1.6, "sonic": 2.8, "normal": 1.0}
	for id in ["fast", "sonic", "normal"]:
		pills[id].pressed.emit()
		check(events.walk_speed == id and is_equal_approx(events.walk_multiplier(), multipliers[id]), "choosing %s sets the multiplier to %.1f" % [id, multipliers[id]])
		check(pills[id].get_meta("selected") and pills.values().filter(func(b): return b.get_meta("selected")).size() == 1, "%s is the one gold pill" % id)
		var kept := ConfigFile.new()
		check(kept.load(test_cfg) == OK and kept.get_value("gameplay", "walk_speed", "") == id, "%s is written to the settings file (the test path)" % id)
	# The choice survives closing and opening the menu, and a new start of the game.
	pills.sonic.pressed.emit()
	menu.close()
	menu.open()
	menu.nav["settings"].pressed.emit()
	menu.subs["gameplay"].pressed.emit()
	var again = menu._right.find_child("walk_sonic", true, false)
	check(again.get_meta("selected") and events.walk_speed == "sonic", "Sonic is still chosen after the menu is closed and opened")
	events.set_walk_speed("normal")
	menu._apply_saved_settings()
	check(events.walk_speed == "sonic", "the saved choice is applied at start (Sonic read back from the file)")
	# The keyboard: focus a pill and press Enter.
	var fast_pill = menu._right.find_child("walk_fast", true, false)
	fast_pill.grab_focus()
	check(root.gui_get_focus_owner() == fast_pill, "a pill can have the keyboard")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	var release := enter.duplicate()
	release.pressed = false
	root.push_input(release)
	await process_frame
	check(events.walk_speed == "fast" and menu._right.find_child("walk_fast", true, false).get_meta("selected"), "Enter on a focused pill chooses it")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_cfg))
	menu.settings_path = menu.SETTINGS_PATH
	menu.persist_settings = null
	check(not menu._persisting(), "a test keeps no real settings file")
	events.set_walk_speed("normal")
	menu.close()
	menu.open()
	menu.nav["settings"].pressed.emit()
	menu.subs["gameplay"].pressed.emit()


func _tab(shift: bool) -> InputEvent:
	var event := InputEventKey.new()
	event.keycode = KEY_TAB
	event.physical_keycode = KEY_TAB
	event.shift_pressed = shift
	event.pressed = true
	return event


func _right_click() -> InputEvent:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = Vector2(300, 200)
	event.global_position = event.position
	event.pressed = true
	return event


func _clear_saves(save: Node) -> void:
	for slot in save.SLOTS + 1:
		if FileAccess.file_exists(save.slot_path(slot)):
			DirAccess.remove_absolute(save.slot_path(slot))


func _esc() -> InputEvent:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	return event


func _texts(node: Node) -> Array:
	var out: Array = []
	if node is Label:
		out.append((node as Label).text)
	elif node is Button:
		out.append((node as Button).text)
	for child in node.get_children():
		out.append_array(_texts(child))
	return out


func _find_picture(menu) -> TextureRect:
	for child in menu._stage.get_children():
		if child is TextureRect:
			return child
	return null


func _find_class(node: Node, class_label: String) -> Node:
	for child in node.get_children():
		if child.get_class() == "Control" and child.get_script() != null and child.get_script().get_global_name() == class_label:
			return child
	return null
