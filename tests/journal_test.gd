extends SceneTree
## Checks: the journal opens and closes (cross, Esc, the Journal button) and holds the game's input; with no clues it says
## so; it lists only the collected clues; selecting a card shows its title and words; adding a clue while it is open
## refreshes it. Run: Godot --headless --path . -s res://tests/journal_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	var events = root.get_node("/root/HudEvents")
	var data = root.get_node("/root/GameData")
	var hud = root.get_node("/root/Hud")
	save.start_new_game()
	var journal = hud.journal

	print("Empty")
	check(journal != null and not journal.visible, "the HUD owns a journal screen, closed at first")
	hud._on_screen_requested("journal")
	check(journal.visible and events.screen_open, "the Journal button opens it and holds the game's input")
	check(journal._cards.is_empty(), "no clue, no cards")
	check(journal._empty_words.visible and journal._empty_words.text == "Nothing in the journal yet", "the empty state shows")
	check(not journal._name.visible, "no card detail in the empty state")
	hud._on_screen_requested("journal")
	check(not journal.visible and not events.screen_open, "the Journal button again closes it and frees the input")

	print("Clues")
	check(data.clues.has("EV-CL-001") and data.clues.has("EV-CL-002") and data.clues.has("EV-CL-003"), "clue data is loaded")
	save.add_clue("EV-CL-002")
	save.add_clue("EV-CL-001")
	journal.show_journal()
	check(journal._cards.size() == 2, "two collected clues show two cards")
	check(journal._clue_ids == ["EV-CL-002", "EV-CL-001"], "only the collected clues are listed, in order found")
	check(not journal._clue_ids.has("EV-CL-003"), "a clue not found has no card")
	check(journal._empty_words.visible == false and journal._name.visible, "the empty state is gone")
	check(journal._selected == "EV-CL-002" and journal._name.text == data.clues["EV-CL-002"]["title"], "the first card is selected")
	journal._on_card("EV-CL-001")
	check(journal._name.text == data.clues["EV-CL-001"]["title"], "selecting a card shows its title")
	check(journal._found.text == data.clues["EV-CL-001"]["description_found"], "it shows what was found")
	check(journal._meaning.text == data.clues["EV-CL-001"]["description_meaning"], "it shows what it may mean")

	print("Refresh while open")
	save.add_clue("EV-CL-003")
	check(journal._cards.size() == 3, "a clue added while open adds a card")
	check(journal._selected == "EV-CL-001", "the selection stays")
	save.state.collected_clues.append("NOT-A-CLUE")
	journal.refresh()
	check(journal._cards.size() == 3, "an unknown clue id is ignored")

	print("Photographs and facts")
	check(journal._list.get_node_or_null("photographs_heading") == null, "no Photographs heading before a photo is discovered")
	save.discover_evidence("EV-PH-01")
	check(journal._clue_ids.has("EV-PH-01") and journal._list.get_node_or_null("photographs_heading") != null, "a discovered photo is listed under Photographs")
	var opened_photos: Array = []
	events.photo_view_requested.connect(func(id): opened_photos.append(id))
	journal._on_card("EV-PH-01")
	check(opened_photos == ["EV-PH-01"] and hud.viewer.visible, "selecting a photograph opens the photo viewer")
	hud.viewer.close()
	await process_frame
	check(save.evidence_status("EV-PH-01") == "examined", "closing the viewer examines the photo")
	check(journal._name.text == data.evidence["EV-PH-01"]["title"] and journal._found.text.contains("- "), "the photo shows its facts as observations")
	check(journal._meaning.text == "" and not journal._meaning.visible, "evidence shows no theory text")
	save.discover_evidence("EV-CL-004")
	journal._on_card("EV-CL-004")
	check(journal._found.text.contains("Hale") and not journal._found.text.contains("Mara") and not journal._found.text.contains("Witch"), "the journal facts name no one not yet earned")

	print("Closing")
	journal._unhandled_input(_key(KEY_ESCAPE, true))
	check(not journal.visible and not events.screen_open, "Esc closes it")
	journal.show_journal()
	journal._unhandled_input(_key(KEY_J, false))
	check(not journal.visible and not events.screen_open, "J closes it")
	journal.show_journal()
	journal.hide_journal()
	check(not journal.visible and not events.screen_open, "the close button's handler closes it")
	events.screen_open = true
	hud._on_screen_requested("journal")
	check(not journal.visible, "it does not open over another screen")
	events.screen_open = false

	print("J hotkey")
	var stand_in := Node.new()
	root.add_child(stand_in)
	current_scene = stand_in
	await process_frame
	check(hud._corners.visible, "the HUD corners are up (precondition)")
	hud._unhandled_input(_key(KEY_J, false))
	check(journal.visible and events.screen_open, "J opens the journal")
	journal._unhandled_input(_key(KEY_J, false))
	check(not journal.visible and not events.screen_open, "J closes it again")
	events.dialogue_stage = true
	await process_frame
	hud._unhandled_input(_key(KEY_J, false))
	check(not journal.visible, "J is ignored during a dialogue")
	events.dialogue_stage = false
	await process_frame
	events.screen_open = true
	hud._unhandled_input(_key(KEY_J, false))
	check(not journal.visible, "J is ignored while another screen is open")
	events.screen_open = false
	hud.inventory.show_inventory()
	hud._unhandled_input(_key(KEY_J, false))
	check(not journal.visible and hud.inventory.visible, "J is ignored while the inventory is open")
	hud.inventory.hide()
	events.screen_open = false
	hud._unhandled_input(_key(KEY_I, false))
	check(hud.inventory.visible and not journal.visible, "I still opens the inventory")
	hud.inventory.hide()
	events.screen_open = false

	print("Focus kept on refresh")
	journal.show_journal()
	await process_frame
	await process_frame
	var focused = root.gui_get_focus_owner()
	check(focused != null and _card_owns(journal, focused), "a card has keyboard focus when opened")
	journal._on_card("EV-CL-001")
	journal.refresh()
	await process_frame
	await process_frame
	focused = root.gui_get_focus_owner()
	var index: int = journal._clue_ids.find(journal._selected)
	check(journal._selected == "EV-CL-001", "the selected card stays selected after a refresh")
	check(focused != null and index >= 0 and _card_owns_at(journal, focused, index), "focus is on the selected card after a refresh")
	save.add_clue("EV-CL-002")
	journal.hide_journal()

	print("%d failure(s)" % failures.size())
	quit(1 if failures.size() > 0 else 0)


func _key(code: Key, cancel: bool) -> InputEvent:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	if cancel:
		event.physical_keycode = code
	return event


func _card_owns(journal, node) -> bool:
	for i in journal._cards.size():
		if _card_owns_at(journal, node, i):
			return true
	return false


func _card_owns_at(journal, node, index: int) -> bool:
	var card = journal._cards[index]
	return node == card or card.is_ancestor_of(node)
