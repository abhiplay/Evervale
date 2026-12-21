extends "res://tests/playtest_lib.gd"
## QA playtest driver: the pause menu, windowed, real simulated key/mouse input. Needs a window. Uses the test save only
## (SaveSystem saves to evervale_test_save.json under res://tests/), and ends its own process.
## Usage: -s res://tests/playtest_pause.gd -- <phase> [width height]
##  main: open in town, every section and sub-item, hover, freeze, resume.
##  keys: Up/Down on the left list, Enter to drill down, Right/Tab into the page, Left back, Esc stepping, Back, the cross.
##  game_and_leave: Save, Load (asks, cancel), Main Menu and Exit questions (Esc and Cancel).
##  settings: volume slider and fullscreen toggle. The menu keeps them in a test file of its own
##            (user://evervale_test_settings.cfg, removed at the end); the player's settings file and save are never touched.
##  size W H: re-opens the menu at another window size.   blocks: Esc over a dialogue, journal, inventory.
##  full: a mid-game save (missions done, clues, a photograph, items, rumours, memories, favours, trust), every page, the
##        Missions toggle, the inventory selection and the world map zoomed and panned.
##  fresh: a game just settled in (nothing found yet), every page: the empty states.

const TOWN := "res://scenes/TownSquare.tscn"
var pm
var win := Vector2i(1600, 900)


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else "main"
	if args.size() > 2:
		win = Vector2i(int(args[1]), int(args[2]))
	prefix = "p" + phase
	await boot()
	if str(save.save_path) != str(save.TEST_SAVE_PATH):
		say("REFUSING: not on the test save (%s)" % str(save.save_path))
		finish(1)
		return
	if win.x > 0:
		DisplayServer.window_set_size(win)
	await wait(0.5)
	call(phase)


## Shift+Tab as the keyboard sends it: one Tab key event with the Shift modifier on it.
func shift_tab() -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_TAB
		e.physical_keycode = KEY_TAB
		e.shift_pressed = true
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.08)
	await pace()


func sig() -> Vector2:
	# Sum of the positions of every 2D node in the scene: changes if anything walks.
	var total := Vector2.ZERO
	for n in cur().find_children("*", "Node2D", true, false):
		total += (n as Node2D).global_position
	return total


func focus_name() -> String:
	var o = root.gui_get_focus_owner()
	return "none" if o == null else "%s:%s" % [o.name, str(o.get("text"))]


func btn(node_name: String):
	return pm.find_child(node_name, true, false)


func click_ctrl(c) -> void:
	await click(c.get_global_rect().get_center())


func subbtn(id: String):
	return pm.subs.get(id)


func start() -> void:
	settled()
	await go_scene(TOWN)
	pm = hud().pause_menu
	say("window=%s viewport=%s" % [str(DisplayServer.window_get_size()), str(root.get_visible_rect().size)])


func open_menu() -> void:
	await tap(KEY_ESCAPE)
	await wait(0.5)


func state() -> String:
	return "is_open=%s paused=%s screen=%s tab=%s confirming=[%s] focus=%s" % [str(pm.is_open), str(paused), pm.screen, pm.tab, pm.confirming, focus_name()]


## Opens a section from the root and shoots each of its sub-items, then goes back to the root.
func sweep(screen_id: String) -> void:
	await click_ctrl(pm.nav[screen_id])
	await wait(0.4)
	say("SCREEN %s: %s" % [screen_id, state()])
	await shot(screen_id + "_" + pm.tab)
	var first := true
	for def in pm.SECTIONS[screen_id].subs:
		if first:
			first = false
			continue
		await click_ctrl(subbtn(def[0]))
		await wait(0.4)
		say("  SUB %s/%s: %s" % [screen_id, def[0], state()])
		await shot(screen_id + "_" + def[0])
	await click_ctrl(btn("back"))
	await wait(0.3)


func main() -> void:
	await start()
	say("SETUP save_path=%s" % str(save.save_path))
	await shot("free_play")
	var a := sig()
	await wait(1.0)
	say("FREE: node-position sum changes over 1s? %s" % str(a != sig()))
	await open_menu()
	say("OPENED: " + state())
	await shot("root_open")
	var f1 := sig()
	await wait(2.0)
	var f2 := sig()
	say("FROZEN: positions equal over 2s=%s" % str(f1 == f2))
	await mouse_move(pm.nav["journal"].get_global_rect().get_center())
	await wait(0.3)
	say("HOVER journal: hovered=%s" % str(pm.nav["journal"].is_hovered()))
	await shot("hover_journal")
	for id in ["journal", "inventory", "map", "game", "settings", "leave"]:
		await sweep(id)
	say("BACK AT ROOT: " + state())
	await click_ctrl(pm.nav["resume"])
	await wait(0.3)
	say("AFTER click Resume (menu should be closed): " + state())
	await wait(1.0)
	say("RESUMED: positions change after resume=%s" % str(sig() != f2))
	finish()


func keys() -> void:
	await start()
	await open_menu()
	say("OPEN: " + state())
	await tap(KEY_DOWN)
	say("Down1: " + state())
	await tap(KEY_DOWN)
	say("Down2: " + state())
	await shot("kb_down2")
	await tap(KEY_UP)
	say("Up (Journal): " + state())
	await tap(KEY_ENTER)
	await wait(0.4)
	say("Enter on Journal (drills down): " + state())
	await shot("kb_journal_enter")
	await tap(KEY_DOWN)
	say("Down on sub-items: " + state())
	await tap(KEY_ENTER)
	await wait(0.4)
	say("Enter on Missions: " + state())
	await tap(KEY_RIGHT)
	say("Right into the page: " + state())
	await shot("kb_right_into_page")
	await tap(KEY_LEFT)
	say("Left back: " + state())
	await tap(KEY_TAB)
	say("Tab into the page: " + state())
	await tap(KEY_TAB, 0.08)
	await shift_tab()
	say("Shift+Tab: " + state())
	# The Tab loop: from the chosen sub-item through every control of the page and back to it, never onto the cross.
	pm.subs["missions"].grab_focus()
	await wait(0.1)
	var loop := []
	for i in 6:
		await tap(KEY_TAB)
		loop.append(focus_name())
	say("TAB LOOP from Missions: " + " -> ".join(PackedStringArray(loop)))
	await shift_tab()
	say("Shift+Tab from Missions: " + focus_name())
	await tap(KEY_ESCAPE)
	await wait(0.4)
	say("Esc from the section: " + state())
	# The inventory by keys: Right walks the grid, the detail follows, and Right from the last column reaches its button.
	save.state.inventory["letter_arthur"] = 1
	save.state.inventory["key_strange"] = 1
	await click_ctrl(pm.nav["inventory"])
	await wait(0.4)
	await tap(KEY_RIGHT)
	say("INV Right into the grid: focus=%s chosen=%s" % [focus_name(), pm.selected_item])
	for i in 3:
		await tap(KEY_RIGHT)
		await wait(0.1)
		say("INV Right: focus=%s chosen=%s" % [focus_name(), pm.selected_item])
	await shot("kb_inventory")
	await tap(KEY_LEFT)
	say("INV Left back: focus=%s chosen=%s" % [focus_name(), pm.selected_item])
	await tap(KEY_ESCAPE)
	await wait(0.4)
	pm.nav["journal"].grab_focus()
	await wait(0.1)
	await shot("kb_after_esc1")
	# Down to Map (index 3) and into the world map: the arrow keys pan it there.
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await wait(0.4)
	say("Enter (Map): " + state())
	await tap(KEY_RIGHT)
	var before: Vector2 = pm.map_center
	await tap(KEY_RIGHT)
	await tap(KEY_DOWN)
	say("Arrows on the map: focus=%s center %s -> %s" % [focus_name(), str(before), str(pm.map_center)])
	await tap(KEY_EQUAL)
	say("+ on the map: zoom=%s" % str(pm.map_zoom))
	await shot("kb_map_panned")
	await tap(KEY_ESCAPE)
	await wait(0.3)
	say("Esc from the map: " + state())
	await click_ctrl(pm.nav["settings"])
	await wait(0.3)
	await click_ctrl(btn("back"))
	await wait(0.4)
	say("Back button: " + state())
	await click_ctrl(pm.nav["game"])
	await wait(0.3)
	await tap(KEY_ESCAPE)
	await wait(0.3)
	say("Esc1 (section->root): " + state())
	var still := sig()
	await tap(KEY_ESCAPE)
	await wait(0.3)
	say("Esc2 (root->resume): " + state())
	await wait(1.0)
	say("Game running again (positions change)=%s" % str(sig() != still))
	await open_menu()
	await click(pm._stage.get_global_transform_with_canvas() * Vector2(1396 + 33, 66 + 33))
	await wait(0.3)
	say("After clicking the cross: " + state())
	finish()


func game_and_leave() -> void:
	await start()
	await open_menu()
	var mtime0 := FileAccess.get_modified_time(save.save_path)
	await click_ctrl(pm.nav["game"])
	await wait(0.3)
	await shot("save_page")
	await click_ctrl(btn("save_button"))
	await wait(0.4)
	say("SAVE: status=[%s] mtime before=%d after=%d file=%s" % [str(btn("status").text) if btn("status") else "none", mtime0, FileAccess.get_modified_time(save.save_path), str(save.save_path)])
	await shot("save_done")
	await click_ctrl(subbtn("load"))
	await wait(0.3)
	await shot("load_page")
	await click_ctrl(btn("load_button"))
	await wait(0.4)
	say("LOAD asked: " + state())
	await shot("load_confirm")
	await click_ctrl(btn("cancel_button"))
	await wait(0.3)
	say("LOAD cancelled: " + state() + " scene=" + scene_name().get_file())
	await click_ctrl(btn("back"))
	await wait(0.3)
	await click_ctrl(pm.nav["leave"])
	await wait(0.4)
	say("MENU asked: " + state())
	await shot("menu_confirm")
	await tap(KEY_ESCAPE)
	await wait(0.3)
	say("MENU Esc (back to the root): " + state() + " scene=" + scene_name().get_file())
	await click_ctrl(pm.nav["leave"])
	await wait(0.3)
	await click_ctrl(subbtn("exit"))
	await wait(0.4)
	say("EXIT asked: " + state())
	await shot("exit_confirm")
	await click_ctrl(btn("cancel_button"))
	await wait(0.3)
	say("EXIT cancelled: " + state() + " scene=" + scene_name().get_file())
	await tap(KEY_ESCAPE)
	say("closed: " + state())
	finish()


func settings() -> void:
	await start()
	# The player's own settings file is only read here, to show it is the same at the end.
	var real_cfg := ProjectSettings.globalize_path("user://evervale_settings.cfg")
	var existed := FileAccess.file_exists(real_cfg)
	var cfg_before := FileAccess.get_file_as_bytes(real_cfg) if existed else PackedByteArray()
	var cfg := ProjectSettings.globalize_path("user://evervale_test_settings.cfg")
	var vsync0 := DisplayServer.window_get_vsync_mode()
	say("player's settings file existed before: %s" % str(existed))
	pm.settings_path = "user://evervale_test_settings.cfg"
	pm.persist_settings = true
	var vol0 := AudioServer.get_bus_volume_db(0)
	await open_menu()
	await click_ctrl(pm.nav["settings"])
	await wait(0.3)
	var slider = pm.find_child("volume_slider", true, false)
	say("slider value=%s db=%s" % [str(slider.value), str(vol0)])
	var r: Rect2 = slider.get_global_rect()
	# The drawn track runs from half a knob in at each end (20 frame px, scaled with the book).
	var inset: float = 20.0 * pm._stage.scale.x
	var track := Rect2(r.position.x + inset, r.position.y, r.size.x - 2.0 * inset, r.size.y)
	await click(Vector2(track.position.x + track.size.x * 0.25, r.get_center().y))
	await wait(0.3)
	say("slider after click at 25%% of the drawn track: value=%s db=%s label=%s" % [str(slider.value), str(AudioServer.get_bus_volume_db(0)), btn("volume_label").text])
	await shot("settings_vol25")
	slider.grab_focus()
	await tap(KEY_RIGHT)
	say("slider after Right key: value=%s" % str(slider.value))
	if FileAccess.file_exists(cfg):
		say("cfg: " + FileAccess.get_file_as_string(cfg).replace("\n", " | "))
	await click(Vector2(r.position.x + r.size.x * 1.0 - 2, r.get_center().y))
	await wait(0.2)
	say("slider max: value=%s db=%s" % [str(slider.value), str(AudioServer.get_bus_volume_db(0))])
	var he = root.get_node("/root/HudEvents")
	await click_ctrl(subbtn("gameplay"))
	await wait(0.3)
	say("gameplay: walk speed=%s x%s" % [he.walk_speed, str(he.walk_multiplier())])
	await shot("settings_gameplay_normal")
	await click_ctrl(btn("walk_sonic"))
	await wait(0.3)
	say("clicked Sonic: walk speed=%s x%s; cfg: %s" % [he.walk_speed, str(he.walk_multiplier()), FileAccess.get_file_as_string(cfg).replace("\n", " | ")])
	await shot("settings_gameplay_sonic")
	btn("walk_fast").grab_focus()
	await wait(0.2)
	await shot("settings_gameplay_fast_focused")
	await tap(KEY_ENTER)
	say("Enter on Fast: walk speed=%s" % he.walk_speed)
	await shot("settings_gameplay_fast")
	he.set_walk_speed("normal")
	await click_ctrl(subbtn("graphics"))
	await wait(0.3)
	var fs = pm.find_child("fullscreen", true, false)
	say("fullscreen toggle initial=%s mode=%s" % [str(fs.button_pressed), str(DisplayServer.window_get_mode())])
	await shot("settings_graphics")
	await click_ctrl(fs)
	await wait(1.0)
	say("after click: mode=%s (3=fullscreen) size=%s" % [str(DisplayServer.window_get_mode()), str(DisplayServer.window_get_size())])
	await shot("settings_fullscreen")
	await wait(0.3)
	fs = pm.find_child("fullscreen", true, false)
	await click_ctrl(fs)
	await wait(1.0)
	say("after toggle back: mode=%s (0=windowed) size=%s" % [str(DisplayServer.window_get_mode()), str(DisplayServer.window_get_size())])
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	# restore: the settings file exactly as it was (removed if there was none), the volume and vertical sync
	pm._set_volume(1.0)
	AudioServer.set_bus_volume_db(0, vol0)
	DisplayServer.window_set_vsync_mode(vsync0)
	pm.settings_path = pm.SETTINGS_PATH
	pm.persist_settings = null
	if FileAccess.file_exists(cfg):
		DirAccess.remove_absolute(cfg)
	var same := FileAccess.file_exists(real_cfg) == existed and (not existed or FileAccess.get_file_as_bytes(real_cfg) == cfg_before)
	say("test cfg removed=%s; player's settings file unchanged=%s; save in use=%s" % [str(not FileAccess.file_exists(cfg)), str(same), str(save.save_path)])
	finish()


func size() -> void:
	await start()
	await open_menu()
	await shot("size_%dx%d_root" % [win.x, win.y])
	await click_ctrl(pm.nav["journal"])
	await wait(0.4)
	await shot("size_%dx%d_journal" % [win.x, win.y])
	await click_ctrl(btn("back"))
	await wait(0.3)
	await click_ctrl(pm.nav["settings"])
	await wait(0.4)
	await click_ctrl(subbtn("controls"))
	await wait(0.4)
	await shot("size_%dx%d_controls" % [win.x, win.y])
	say("stage scale=%s pos=%s viewport=%s window=%s" % [str(pm._stage.scale), str(pm._stage.position), str(root.get_visible_rect().size), str(DisplayServer.window_get_size())])
	finish()


func blocks() -> void:
	await start()
	cur().scene_dialogue.say("Coco", ["Hello there, this is a test line."])
	await wait(0.8)
	say("dialogue open=%s" % str(dialogue_open()))
	await tap(KEY_ESCAPE)
	await wait(0.4)
	say("Esc over dialogue: menu open=%s dialogue_open=%s" % [str(pm.is_open), str(dialogue_open())])
	await shot("esc_over_dialogue")
	if pm.is_open:
		pm.close()
	for i in 6:
		if not dialogue_open():
			break
		await tap(KEY_E)
		await wait(0.5)
	say("dialogue closed=%s" % str(not dialogue_open()))
	await tap(KEY_J)
	await wait(0.6)
	say("journal visible=%s" % str(hud().journal.visible))
	await tap(KEY_ESCAPE)
	await wait(0.5)
	say("Esc in journal: journal visible=%s menu open=%s" % [str(hud().journal.visible), str(pm.is_open)])
	if pm.is_open:
		pm.close()
	await tap(KEY_I)
	await wait(0.6)
	say("inventory visible=%s" % str(hud().inventory.visible))
	await tap(KEY_ESCAPE)
	await wait(0.5)
	say("Esc in inventory: inventory visible=%s menu open=%s" % [str(hud().inventory.visible), str(pm.is_open)])
	if pm.is_open:
		pm.close()
	await tap(KEY_ESCAPE)
	await wait(0.5)
	say("Esc again over free play: menu open=%s" % str(pm.is_open))
	if pm.is_open:
		pm.close()
	finish()


## A mid-game save for the content and fit checks: everything up to A Name from the Past done (settled_post_name), plus the
## Gardening journal and the Hale photograph found, the noticeboard read, two memories, two favours done, trust, one trail
## mark, some places, and items (one of each, as the game gives them). Test save only.
func full() -> void:
	settled()
	settled_post_name()
	save.discover_evidence("EV-CL-004")
	save.discover_evidence("EV-PH-01")
	var w: Dictionary = save.state.world_state
	for k in ["board_read", "memory_rose_heard", "memory_henry_heard", "elder_spoken", "rose_hale_told", "fav_message_given",
			"favour_fav_message_done", "fav_poster_given", "favour_fav_poster_done", "cabin_lead_known", "trail_symbol_leaf_seen"]:
		w[k] = true
	var talked: Array = w.get("talked_to", [])
	for who in ["rose_west", "elder_ashby"]:
		if not talked.has(who):
			talked.append(who)
	w["talked_to"] = talked
	save.state.character_trust = {"amelia_bennett": 25, "henry_collins": 5, "rose_west": 5}
	for place in ["town_square", "greenhouse", "forest", "library"]:
		if not save.state.discovered_locations.has(place):
			save.state.discovered_locations.append(place)
	save.state.day = 4
	save.state.current_location = "town_square"
	var inv: Dictionary = save.state.inventory
	for id in ["letter_arthur", "photo_box", "pocket_watch", "key_strange", "doll_rag", "watering_can", "seed_packet_old", "wildflower_lavender"]:
		inv[id] = 1
	save.state.opened_items["hidden_box"] = true
	tracker.update()
	save.save_game()
	await go_scene(TOWN)
	pm = hud().pause_menu
	say("window=%s viewport=%s active=%s" % [str(DisplayServer.window_get_size()), str(root.get_visible_rect().size), str(tracker.active_mission())])
	await _every_page("full")
	finish()


## A game just settled in: nothing found, nothing done but the opening; every page shows its empty state.
func fresh() -> void:
	settled()
	save.state.current_location = "home"
	if FileAccess.file_exists(save.save_path):
		DirAccess.remove_absolute(save.save_path)
	await go_scene("res://scenes/ExteriorHome.tscn")
	pm = hud().pause_menu
	say("window=%s viewport=%s active=%s has_save=%s" % [str(DisplayServer.window_get_size()), str(root.get_visible_rect().size), str(tracker.active_mission()), str(save.has_save())])
	await _every_page("fresh")
	finish()


func _every_page(label: String) -> void:
	await open_menu()
	say("ROOT: " + state())
	await shot(label + "_root")
	for id in ["journal", "inventory", "map", "game", "settings", "leave"]:
		await sweep(id)
	# The Missions toggle, the long Journal pages scrolled to the end, an inventory slot chosen, the map zoomed and panned.
	await click_ctrl(pm.nav["journal"])
	await wait(0.3)
	await click_ctrl(subbtn("missions"))
	await wait(0.3)
	await click_ctrl(btn("view_completed"))
	await wait(0.4)
	say("MISSIONS completed: view=%s" % pm.mission_view)
	await shot("journal_missions_completed")
	for sub_id in ["story", "discoveries", "notes"]:
		await click_ctrl(subbtn(sub_id))
		await wait(0.3)
		var s = pm._right.find_child("scroll", true, false)
		if s != null:
			s.scroll_vertical = 10000
			await wait(0.3)
			await shot("journal_" + sub_id + "_end")
	await click_ctrl(btn("back"))
	await wait(0.3)
	await click_ctrl(pm.nav["inventory"])
	await wait(0.3)
	var photo = pm._right.find_child("item_photo_box", true, false)
	if photo != null:
		await click_ctrl(photo)
		await wait(0.4)
		say("INVENTORY chosen: %s" % pm.selected_item)
		await shot("inventory_photo_selected")
	await click_ctrl(btn("back"))
	await wait(0.3)
	await click_ctrl(pm.nav["map"])
	await wait(0.4)
	var zoom_in = btn("zoom_in")
	await click_ctrl(zoom_in)
	await wait(0.2)
	await click_ctrl(zoom_in)
	await wait(0.2)
	var view = btn("map_view")
	var c: Vector2 = view.get_global_rect().get_center()
	await mouse_move(c)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = c * sc() + off()
	down.global_position = down.position
	Input.parse_input_event(down)
	await wait(0.05)
	for i in 6:
		var mv := InputEventMouseMotion.new()
		mv.position = (c + Vector2(-20 * (i + 1), -8 * (i + 1))) * sc() + off()
		mv.global_position = mv.position
		mv.relative = Vector2(-20, -8) * sc()
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(mv)
		await wait(0.03)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = (c + Vector2(-120, -48)) * sc() + off()
	up.global_position = up.position
	Input.parse_input_event(up)
	await wait(0.3)
	say("MAP zoom=%s center=%s" % [str(pm.map_zoom), str(pm.map_center)])
	await shot("map_zoomed_panned")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	say("closed: " + state())


# The viewport is stretched (canvas_items), so logical positions are scaled to window pixels for real mouse events.
func sc() -> Vector2:
	var w := Vector2(DisplayServer.window_get_size())
	var k := minf(w.x / root.get_visible_rect().size.x, w.y / root.get_visible_rect().size.y)
	return Vector2(k, k)


func off() -> Vector2:
	return (Vector2(DisplayServer.window_get_size()) - root.get_visible_rect().size * sc().x) / 2.0


func mouse_move(p: Vector2) -> void:
	var q := p * sc() + off()
	mouse_pos = p
	await wait(0.05)
	var e := InputEventMouseMotion.new()
	e.position = q
	e.global_position = q
	Input.parse_input_event(e)
	await wait(0.05)


func click(p: Vector2) -> void:
	await mouse_move(p)
	await wait(0.05)
	var q := p * sc() + off()
	var d := InputEventMouseButton.new()
	d.position = q
	d.global_position = q
	d.button_index = MOUSE_BUTTON_LEFT
	d.pressed = true
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(d)
	await wait(0.06)
	var u := InputEventMouseButton.new()
	u.position = q
	u.global_position = q
	u.button_index = MOUSE_BUTTON_LEFT
	u.pressed = false
	Input.parse_input_event(u)
	await pace()
