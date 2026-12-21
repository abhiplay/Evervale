extends "res://tests/playtest_lib.gd"
## QA playtest driver: the title screen's menu and its panels, windowed, with real simulated key and mouse events. Needs a window.
## Uses the test save only (SaveSystem saves to evervale_test_save.json when a test script runs) and ends its own process.
## Usage: -s res://tests/playtest_title.gd -- <out_dir> [width height]
## Takes pictures of: the main list, a hovered entry, the keyboard moving, Load Game (empty and with a save), the Continue and New Game
## cards, Settings (the hub and every page), Gallery (empty, with pictures found, the Cutscenes tab, one opened larger), Credits and the Quit card.

const START := "res://scenes/StartScreen.tscn"
var out_dir := ""
var win := Vector2i(960, 540)
var screen


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0] if args.size() > 0 else "C:/Users/IT/AppData/Local/Temp/claude/s/366981846124/scratchpad"
	if args.size() > 2:
		win = Vector2i(int(args[1]), int(args[2]))
	await boot()
	if str(save.save_path) != str(save.TEST_SAVE_PATH):
		say("REFUSING: not on the test save (%s)" % str(save.save_path))
		quit(1)
		return
	DisplayServer.window_set_size(win)
	await wait(0.6)
	await run()
	quit(0)


func snap(label: String) -> void:
	await wait(0.25)
	var path := "%s/title_%dx%d_%s.png" % [out_dir, win.x, win.y, label]
	root.get_texture().get_image().save_png(path)
	say("SHOT " + path)


func focus_name() -> String:
	var o = root.gui_get_focus_owner()
	return "none" if o == null else "%s:%s" % [o.name, str(o.get("text"))]


func sc() -> Vector2:
	var w := Vector2(DisplayServer.window_get_size())
	var k := minf(w.x / root.get_visible_rect().size.x, w.y / root.get_visible_rect().size.y)
	return Vector2(k, k)


func off() -> Vector2:
	return (Vector2(DisplayServer.window_get_size()) - root.get_visible_rect().size * sc().x) / 2.0


func mouse_move(p: Vector2) -> void:
	var q := p * sc() + off()
	var e := InputEventMouseMotion.new()
	e.position = q
	e.global_position = q
	Input.parse_input_event(e)
	await wait(0.12)


func click(p: Vector2) -> void:
	await mouse_move(p)
	var q := p * sc() + off()
	for down in [true, false]:
		var d := InputEventMouseButton.new()
		d.position = q
		d.global_position = q
		d.button_index = MOUSE_BUTTON_LEFT
		d.pressed = down
		d.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		Input.parse_input_event(d)
		await wait(0.06)
	await wait(0.3)


func click_ctrl(c: Control) -> void:
	await click(c.get_global_rect().get_center())


func fresh_screen() -> void:
	if screen != null:
		screen.queue_free()
		await process_frame
	screen = load(START).instantiate()
	root.add_child(screen)
	current_scene = screen
	await wait(1.2)


func run() -> void:
	# 1. A new player: no save file.
	if FileAccess.file_exists(save.save_path):
		DirAccess.remove_absolute(save.save_path)
	save.state = save.new_game_state()
	await fresh_screen()
	say("viewport=%s window=%s focus=%s" % [str(root.get_visible_rect().size), str(DisplayServer.window_get_size()), focus_name()])
	# Move the mouse off the menu so only the keyboard's choice is lit.
	await snap("01_main_new_player")
	await tap(KEY_DOWN)
	say("Down from New Game (Continue is off): focus=%s" % focus_name())
	await tap(KEY_DOWN)
	say("Down again: focus=%s" % focus_name())
	await snap("02_keyboard_second_entry")
	await mouse_move(screen._buttons["gallery"].get_global_rect().get_center())
	say("hover Gallery: focus=%s" % focus_name())
	await snap("03_hover_gallery")
	await tap(KEY_ENTER)
	await wait(0.4)
	say("Enter on Gallery (empty): panel=%s focus=%s" % [str(screen._panel.visible), focus_name()])
	await snap("04_gallery_empty")
	await tap(KEY_ESCAPE)
	say("Esc closes it: panel=%s focus=%s" % [str(screen._panel.visible), focus_name()])
	await click_ctrl(screen._buttons["load_game"])
	say("click Load Game (no save): panel=%s focus=%s" % [str(screen._panel.visible), focus_name()])
	await snap("05_load_empty")
	await click_ctrl(screen._panel_back)
	say("Back: panel=%s" % str(screen._panel.visible))
	await click_ctrl(screen._buttons["credits"])
	await snap("06_credits")
	await tap(KEY_ESCAPE)
	await click_ctrl(screen._buttons["quit"])
	say("click Quit: question=%s kind=%s" % [str(screen._confirm.visible), screen._confirm_kind])
	await snap("07_quit_question")
	await tap(KEY_ESCAPE)
	say("Esc cancels the question: %s focus=%s" % [str(screen._confirm.visible), focus_name()])

	# 2. A player with a save and finds.
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.current_location = "town_square"
	save.state.day = 4
	save.state.current_chapter = 1
	save.discover_evidence("EV-CL-004")
	save.discover_evidence("EV-PH-01")
	for clue in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
		save.state.collected_clues.append(clue)
	save.state.cutscenes_viewed = ["CS-001", "CS-002", "CS-003"]
	save.save_game()
	await fresh_screen()
	await snap("10_main_with_save")
	await click_ctrl(screen._buttons["continue"])
	say("click Continue with a save: card=%s kind=%s focus=%s" % [str(screen._confirm.visible), screen._confirm_kind, focus_name()])
	await snap("10b_continue_card")
	await tap(KEY_ESCAPE)
	await click_ctrl(screen._buttons["load_game"])
	await snap("11_load_with_save")
	await tap(KEY_ESCAPE)
	await click_ctrl(screen._buttons["settings"])
	await snap("12_settings_hub")
	for tab in ["gameplay", "audio", "graphics", "controls"]:
		await click_ctrl(screen._tabs.get_node("tab_" + tab))
		await snap("13_settings_" + tab)
		say("settings %s: title=%s reset=%s apply=%s" % [tab, screen._panel_title.text, str(screen._panel_reset.visible), str(screen._panel_apply.visible)])
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	await click_ctrl(screen._buttons["gallery"])
	await snap("14_gallery_seeded")
	await click_ctrl(screen._tabs.get_node("tab_cutscenes"))
	await snap("14b_gallery_cutscenes")
	await click_ctrl(screen._tabs.get_node("tab_illustrations"))
	var tile = screen._body.find_child("tile_EV-PH-01", true, false)
	if tile != null:
		await click_ctrl(tile)
		await snap("15_gallery_viewer")
	await tap(KEY_ESCAPE)
	say("Esc from the viewer: panel=%s viewing=%s" % [str(screen._panel.visible), str(screen._viewing)])
	await tap(KEY_ESCAPE)
	say("Esc closes: panel=%s focus=%s" % [str(screen._panel.visible), focus_name()])
	await mouse_move(screen._buttons["new_game"].get_global_rect().get_center())
	await snap("16_hover_new_game")
	await click_ctrl(screen._buttons["new_game"])
	say("click New Game with a save: question=%s" % str(screen._confirm.visible))
	await snap("17_new_game_card")
	DirAccess.remove_absolute(save.save_path)
