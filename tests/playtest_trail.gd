extends "res://tests/playtest_lib.gd"
## QA playtest driver: Signs on the Trail (EV-MQ-005) and puzzle EV-PZ-001. Real simulated key/mouse input only.
## Usage: -s res://tests/playtest_trail.gd -- <phase>   Needs a window.
##  inert: marks do nothing before the mission.   keys: key-walk W03>W04>W05, find marks (snap "marks").
##  clicks: click-walk the same route.   pmouse / pkeys: puzzle by mouse / keys from snap "marks".
##  take: (after pmouse, snap "solved") take contents.   again: re-enter, reload, no duplicates.   mid: leave mid-puzzle.

const W03 := "res://scenes/woodland/W03.tscn"
const W04 := "res://scenes/woodland/W04.tscn"
const W05 := "res://scenes/woodland/W05.tscn"
const LEAF := Vector2(1566, 520)
const FENCE := Vector2(516, 322)
const LENS := Vector2(978, 58)
const CACHE := Vector2(1196, 246)
const W03_ROUTE := [Vector2(545, 770), Vector2(570, 690), Vector2(600, 610), Vector2(650, 530), Vector2(740, 470), Vector2(830, 420), Vector2(930, 390), Vector2(1040, 360), Vector2(1150, 350), Vector2(1260, 330), Vector2(1350, 290), Vector2(1440, 290), Vector2(1490, 350), Vector2(1510, 430), Vector2(1520, 500), Vector2(1535, 520)]
const W03_TO_W04 := [Vector2(1510, 430), Vector2(1490, 350), Vector2(1440, 290), Vector2(1400, 250), Vector2(1450, 200), Vector2(1500, 150), Vector2(1560, 100), Vector2(1610, 50), Vector2(1640, 12)]
const W04_ROUTE := [Vector2(250, 780), Vector2(400, 690), Vector2(466, 600), Vector2(590, 585), Vector2(592, 450), Vector2(585, 350), Vector2(575, 325)]
const W04_TO_W05 := [Vector2(590, 585), Vector2(692, 600), Vector2(794, 625), Vector2(922, 630), Vector2(1048, 610), Vector2(1144, 590), Vector2(1247, 505), Vector2(1323, 440), Vector2(1412, 370), Vector2(1483, 305), Vector2(1565, 233), Vector2(1641, 150), Vector2(1655, 90)]
const W05_TO_LENS := [Vector2(230, 710), Vector2(330, 640), Vector2(480, 590), Vector2(620, 570), Vector2(750, 530), Vector2(840, 470), Vector2(845, 380), Vector2(840, 250), Vector2(835, 150), Vector2(890, 80), Vector2(950, 60)]
const W05_LENS_BACK := [Vector2(890, 80), Vector2(835, 150), Vector2(840, 300), Vector2(845, 400)]
const W05_TO_CACHE := [Vector2(230, 710), Vector2(330, 640), Vector2(480, 590), Vector2(620, 570), Vector2(750, 530), Vector2(840, 470), Vector2(900, 420), Vector2(1000, 400), Vector2(1100, 390), Vector2(1170, 380), Vector2(1175, 320), Vector2(1180, 275)]
const KEYS := ["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen", "puzzle_pz001_solved", "trail_cache_opened", "trail_signs_rewarded", "north_trail_open", "cabin_route_known"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else "keys"
	prefix = "t" + phase
	await boot()
	call(phase)


func user_file() -> String:
	return ProjectSettings.globalize_path("user://evervale_test_save.json")


func snap(n: String) -> void:
	save.save_game()
	DirAccess.copy_absolute(user_file(), OUT + "tsnap_" + n + ".json")


func restore(n: String) -> void:
	DirAccess.copy_absolute(OUT + "tsnap_" + n + ".json", user_file())
	save.load_game()
	save.state.pending_spawn = ""


func trust() -> int:
	return int(save.state.character_trust.get("amelia_bennett", 0))


func info(label: String) -> void:
	var parts: Array[String] = []
	for k in KEYS:
		parts.append("%s=%s" % [k, str(world().get(k, false))])
	var inv: Dictionary = save.state.inventory
	say("INFO <%s> %s | key=%s map=%s | amelia=%d | done005=%s | notes=%d | OBJ[%s]" % [label, " ".join(PackedStringArray(parts)), str(inv.get("trail_cache_key", 0)), str(inv.get("cabin_map_partial", 0)), trust(), str(save.state.completed_missions.has("EV-MQ-005")), notes.size(), objective()])


func crop_world(label: String, wp: Vector2, half: float = 110.0) -> void:
	var c := w2s(wp)
	var r := Rect2i(Vector2i(int(c.x - half), int(c.y - half)), Vector2i(int(half * 2), int(half * 2)))
	var full := root.get_texture().get_image()
	r = r.intersection(Rect2i(Vector2i.ZERO, full.get_size()))
	var part := full.get_region(r).duplicate()
	part.resize(part.get_width() * 3, part.get_height() * 3, Image.INTERPOLATE_NEAREST)
	shots += 1
	var path := "%s%s_%02d_%s.png" % [OUT, prefix, shots, label]
	part.save_png(path)
	say("SHOT " + path.get_file())


func enter(path: String, spawn: String) -> void:
	save.state.pending_spawn = spawn
	await go_scene(path)


func ppos() -> Vector2:
	return cur().player.position


func walk(points: Array, tag: String = "") -> void:
	for p in points:
		await key_walk(p, 14.0, 9.0)
		if scene_name().get_file().get_basename() != tag and tag != "":
			say("  scene changed during walk: " + scene_name().get_file())
			return
	say("  walk end pos=(%d,%d) prompt=[%s]" % [ppos().x, ppos().y, prompt_text()])


## Presses E at a mark, logs prompt/dialogue/objective.
func inspect(label: String, wp: Vector2) -> void:
	var d := ppos().distance_to(wp)
	say("INSPECT %s: player (%d,%d) dist to mark %.0f, prompt=[%s]" % [label, ppos().x, ppos().y, d, prompt_text()])
	await shot(label + "_before")
	await crop_world(label + "_crop", wp)
	await tap(KEY_E)
	await wait(0.4)
	say("  dialogue open=%s" % dialogue_open())
	await read_dialogue(30.0)
	say("  obj after: " + objective())
	info(label)


func start_state() -> void:
	settled_post_name()
	say("START active=%s step=%s" % [tracker.active_mission(), str(tracker.current_step().get("title", ""))])


# ---------------------------------------------------------------- phases

func inert() -> void:
	settled_post_name()
	var held: String = save.state.collected_clues.pop_back()
	tracker.update()
	say("INERT start: active=%s (clue %s withheld)" % [tracker.active_mission(), held])
	await enter(W03, "from_W01")
	await walk(W03_ROUTE, "W03")
	say("W03 near leaf: prompt=[%s] items=%s" % [prompt_text(), str(cur().interactables.map(func(i): return i.id))])
	await crop_world("inert_leaf", LEAF)
	await tap(KEY_E)
	say("  after E: dialogue=%s flag=%s" % [dialogue_open(), str(world().get("trail_symbol_leaf_seen", false))])
	await click_world(LEAF)
	await wait(3.0)
	say("  after clicking the mark spot: pos=(%d,%d) dialogue=%s flag=%s" % [ppos().x, ppos().y, dialogue_open(), str(world().get("trail_symbol_leaf_seen", false))])
	await enter(W05, "from_W04")
	await walk(W05_TO_CACHE, "W05")
	say("W05 near cache: prompt=[%s]" % prompt_text())
	await tap(KEY_E)
	say("  after E: dialogue=%s flag=%s" % [dialogue_open(), str(world().get("puzzle_pz001_solved", false))])
	info("inert end")
	finish()


func keys() -> void:
	start_state()
	await enter(W03, "from_W01")
	say("OBJ at start: " + objective())
	await shot("w03_arrive")
	await walk(W03_ROUTE, "W03")
	await inspect("leaf", LEAF)
	# Re-inspect (lines_again) and check no double counting
	await tap(KEY_E)
	await wait(0.3)
	await read_dialogue(20.0)
	info("leaf re-inspect")
	await walk(W03_TO_W04, "W03")
	await wait(1.0)
	say("now in " + scene_name().get_file())
	await shot("w04_arrive")
	await walk(W04_ROUTE, "W04")
	await key_walk(Vector2(572, 325), 6.0, 4.0)
	say("W04 natural spot pos=(%d,%d) prompt=[%s]" % [ppos().x, ppos().y, prompt_text()])
	for tx in [560, 548, 530]:
		await key_walk(Vector2(tx, 325), 3.0, 2.0)
		say("  W04 spot pos=(%d,%d) prompt=[%s]" % [ppos().x, ppos().y, prompt_text()])
	await key_walk(Vector2(572, 325), 6.0, 4.0)
	if prompt_text() != "Carved mark":
		await key_walk(Vector2(540, 325), 3.0, 3.0)
	await inspect("fence", FENCE)
	await walk(W04_TO_W05, "W04")
	await wait(1.0)
	say("now in " + scene_name().get_file())
	await shot("w05_arrive")
	await walk(W05_TO_LENS, "W05")
	await inspect("lens", LENS)
	await walk(W05_LENS_BACK, "W05")
	await walk(W05_TO_CACHE.slice(5), "W05")
	say("at cache, pos=(%d,%d) prompt=[%s]" % [ppos().x, ppos().y, prompt_text()])
	await crop_world("cache_closed", CACHE, 130.0)
	await shot("cache_closed_full")
	snap("marks")
	info("end keys, snap marks saved")
	finish()


func click_go(target: Vector2, label: String) -> void:
	await click_walk(target, 25.0)
	await wait(0.5)
	say("  %s click-walk end pos=(%d,%d) prompt=[%s] dialogue=%s" % [label, ppos().x, ppos().y, prompt_text(), dialogue_open()])
	if root.get_node("/root/HudEvents").screen_open:
		say("  !! click landed on a HUD button: a screen opened (screen_open=true); closing with Esc")
		await shot("hud_screen_opened_by_click")
		await tap(KEY_ESCAPE)
		await wait(0.4)


func clicks() -> void:
	start_state()
	await enter(W03, "from_W01")
	say("leaf mark screen pos = %s ; viewport %s" % [str(w2s(LEAF)), str(root.get_visible_rect().size)])
	await click_go(Vector2(1000, 370), "path mid")
	await click_go(Vector2(1350, 290), "path near pocket")
	await click_go(Vector2(1490, 350), "pocket")
	await click_go(Vector2(1520, 470), "pocket lower")
	await click_go(LEAF, "click on the leaf mark itself")
	say("  pos=(%d,%d) prompt=[%s] screen_open=%s" % [ppos().x, ppos().y, prompt_text(), str(root.get_node("/root/HudEvents").screen_open)])
	await shot("after_click_on_leaf_spot")
	if prompt_text() != "Carved mark":
		say("  click did not get within range: dist %.0f" % ppos().distance_to(LEAF))
		await key_walk(Vector2(1535, 520), 6.0, 4.0)
	await inspect("click_leaf", LEAF)
	await click_go(Vector2(1440, 290), "back toward exit")
	await click_go(Vector2(1450, 200), "toward exit")
	await click_go(Vector2(1560, 100), "toward exit 2")
	await key_walk(Vector2(1640, 10), 8.0, 6.0)
	await wait(1.5)
	say("now in " + scene_name().get_file())
	info("end click")
	snap("marks_click")
	finish()


# Lens first, then leaf, then fence: reads the lens line at each step.
func lensfirst() -> void:
	start_state()
	await enter(W05, "from_W04")
	await walk(W05_TO_LENS, "W05")
	await inspect("lensfirst_lens", LENS)
	await walk(W05_LENS_BACK, "W05")
	await enter(W03, "from_W01")
	await walk(W03_ROUTE, "W03")
	await inspect("lensfirst_leaf", LEAF)
	await walk(W03_TO_W04, "W03")
	await wait(1.0)
	await walk(W04_ROUTE, "W04")
	await key_walk(Vector2(572, 325), 6.0, 4.0)
	if prompt_text() != "Carved mark":
		await key_walk(Vector2(540, 325), 3.0, 3.0)
	await inspect("lensfirst_fence", FENCE)
	await enter(W05, "from_W04")
	await walk(W05_TO_CACHE, "W05")
	snap("marks_lens")
	finish()



# ---------------------------------------------------------------- puzzle helpers

func screen():
	return hud().puzzle_screen


func to_cache_from_snap(n: String = "marks") -> void:
	restore(n)
	tracker.update()
	await enter(W05, "from_W04")
	await walk(W05_TO_CACHE, "W05")
	say("at cache: pos=(%d,%d) prompt=[%s] OBJ[%s]" % [ppos().x, ppos().y, prompt_text(), objective()])


func puzzle_text() -> String:
	var s = screen()
	var parts: Array[String] = []
	parts.append("visible=%s screen_open=%s" % [str(s.visible), str(root.get_node("/root/HudEvents").screen_open)])
	parts.append("slots=%s" % str(s._slots))
	parts.append("feedback=[%s]" % s._feedback.text)
	parts.append("hint=[%s]" % s._hint.text)
	if s._alt_panel.visible:
		parts.append("alt=[%s]" % s._alt_text.text.replace("\n", " // "))
	var caps: Array[String] = []
	for c in s._symbol_captions:
		caps.append(c.text)
	parts.append("caps=%s" % str(caps))
	var owner = s.get_viewport().gui_get_focus_owner()
	parts.append("focus=%s" % (owner.name + ":" + str(owner.text) if owner != null else "none"))
	return " ".join(PackedStringArray(parts))


func sym_btn(id: String):
	for b in screen()._symbol_buttons:
		if b.name == "Symbol_" + id:
			return b
	return null


func click_ctrl(c) -> void:
	await click(c.get_global_rect().get_center())


func mouse_arrange(order: Array) -> void:
	for id in order:
		await click_ctrl(sym_btn(id))


func try_btn():
	return screen()._try_button


func open_puzzle() -> void:
	await tap(KEY_E)
	await wait(0.6)
	say("OPENED? " + puzzle_text())


func pmouse() -> void:
	await to_cache_from_snap()
	await open_puzzle()
	await shot("puzzle_open")
	say("tooltip/names: " + str(screen()._symbol_buttons.map(func(b): return b.tooltip_text)))
	# Empty try
	await click_ctrl(try_btn())
	say("empty try -> " + puzzle_text())
	var wrong := [["lens", "leaf", "fence"], ["leaf", "lens", "fence"], ["fence", "leaf", "lens"], ["lens", "fence", "leaf"], ["fence", "lens", "leaf"], ["leaf", "lens", "fence"]]
	var n := 0
	for order in wrong:
		await mouse_arrange(order)
		if n == 0:
			await shot("puzzle_arranged_wrong")
		await click_ctrl(try_btn())
		n += 1
		say("wrong #%d %s -> %s | attempts=%d" % [n, str(order), puzzle_text(), int(world().get("puzzles", {}).get("EV-PZ-001", {}).get("attempts", -1))])
		if n == 2 or n == 4 or n == 6:
			await shot("puzzle_hint_%d" % n)
		# clear by clicking filled slots (mouse) for odd, Reset button for even
		if n % 2 == 1:
			for i in 3:
				await click_ctrl(screen()._slot_buttons[i])
			say("  slots clicked clear -> slots=%s" % str(screen()._slots))
		else:
			await click_ctrl(screen()._reset_button)
			say("  Reset clicked -> slots=%s hint=[%s]" % [str(screen()._slots), screen()._hint.text])
	info("after 6 wrong")
	say("harmless check: items key=%s map=%s solved=%s" % [str(save.state.inventory.get("trail_cache_key", 0)), str(save.state.inventory.get("cabin_map_partial", 0)), str(world().get("puzzle_pz001_solved", false))])
	# text description
	await click_ctrl(screen()._alt_button)
	say("text desc -> " + puzzle_text())
	await shot("puzzle_text_desc")
	# click a symbol twice, duplicate refused
	await click_ctrl(sym_btn("leaf"))
	await click_ctrl(sym_btn("leaf"))
	say("leaf twice -> slots=%s" % str(screen()._slots))
	await click_ctrl(screen()._reset_button)
	# partial try
	await click_ctrl(sym_btn("leaf"))
	await click_ctrl(try_btn())
	say("partial try -> " + puzzle_text())
	await click_ctrl(sym_btn("fence"))
	await click_ctrl(sym_btn("lens"))
	await shot("puzzle_correct_arranged")
	await click_ctrl(try_btn())
	await wait(0.2)
	await shot("puzzle_solved_flash")
	await wait(0.8)
	say("after correct: visible=%s screen_open=%s dialogue=%s" % [str(screen().visible), str(root.get_node("/root/HudEvents").screen_open), dialogue_open()])
	await wait(1.0)
	info("after solve")
	await shot("after_solve_cache")
	await crop_world("cache_after_solve", CACHE, 130.0)
	snap("solved")
	await live_after_solve()


func pkeys() -> void:
	await to_cache_from_snap()
	await open_puzzle()
	# 1/2/3 = lens, leaf, fence
	await tap(KEY_1)
	await tap(KEY_2)
	await tap(KEY_3)
	say("keys 1,2,3 -> " + puzzle_text())
	await tap(KEY_ENTER)
	say("Enter wrong -> " + puzzle_text())
	await tap(KEY_BACKSPACE)
	say("Backspace -> slots=%s" % str(screen()._slots))
	await tap(KEY_BACKSPACE)
	await tap(KEY_BACKSPACE)
	await tap(KEY_BACKSPACE)
	say("Backspace x3 more (extra on empty) -> slots=%s" % str(screen()._slots))
	await tap(KEY_2)
	await tap(KEY_3)
	await tap(KEY_ENTER)
	say("partial Enter -> " + puzzle_text())
	await tap(KEY_R)
	say("R -> slots=%s feedback=[%s]" % [str(screen()._slots), screen()._feedback.text])
	for i in 4:
		await tap(KEY_1)
		await tap(KEY_3)
		await tap(KEY_2)
		await tap(KEY_ENTER)
		await tap(KEY_R)
	say("after 5 wrong total -> " + puzzle_text())
	await tap(KEY_T)
	say("T -> " + puzzle_text())
	await tap(KEY_T)
	say("T again -> alt visible=%s" % str(screen()._alt_panel.visible))
	# Tab focus
	for i in 8:
		await tap(KEY_TAB)
		var o = screen().get_viewport().gui_get_focus_owner()
		say("  Tab %d focus=%s" % [i + 1, (o.name + ":" + str(o.text)) if o != null else "none"])
	await shot("puzzle_focus")
	# put marks, then focus Reset and press Enter
	await tap(KEY_2)
	var guard := 0
	while guard < 14:
		var o = screen().get_viewport().gui_get_focus_owner()
		if o == screen()._reset_button:
			break
		await tap(KEY_TAB)
		guard += 1
	await tap(KEY_ENTER)
	say("Enter on focused Reset -> slots=%s focus=%s" % [str(screen()._slots), str(screen().get_viewport().gui_get_focus_owner())])
	# Close via focus
	guard = 0
	while guard < 14:
		var o = screen().get_viewport().gui_get_focus_owner()
		if o != null and str(o.text).begins_with("Close"):
			break
		await tap(KEY_TAB)
		guard += 1
	await tap(KEY_ENTER)
	await wait(0.4)
	say("Enter on Close -> visible=%s screen_open=%s" % [str(screen().visible), str(root.get_node("/root/HudEvents").screen_open)])
	# reopen and solve via keys, Esc first
	await tap(KEY_E)
	await wait(0.5)
	say("reopen -> " + puzzle_text())
	await tap(KEY_ESCAPE)
	say("Esc -> visible=%s screen_open=%s" % [str(screen().visible), str(root.get_node("/root/HudEvents").screen_open)])
	await wait(0.3)
	# walk away with keys works again?
	await tap(KEY_E)
	await wait(0.5)
	await tap(KEY_2)
	await tap(KEY_3)
	await tap(KEY_1)
	await shot("puzzle_keys_correct")
	await tap(KEY_ENTER)
	await wait(1.0)
	say("keys solve -> visible=%s" % str(screen().visible))
	info("after keys solve")
	snap("solved_keys")
	finish()


func take() -> void:
	restore("solved")
	tracker.update()
	await enter(W05, "from_W04")
	await walk(W05_TO_CACHE, "W05")
	say("at cache solved-state: prompt=[%s] OBJ[%s]" % [prompt_text(), objective()])
	await shot("cache_solved_prompt")
	info("before take")
	notes.clear()
	await tap(KEY_E)
	await wait(0.5)
	say("dialogue open=%s" % dialogue_open())
	await read_dialogue(40.0)
	await wait(1.0)
	info("after take")
	say("NOTES: " + str(notes))
	await shot("after_take")
	await crop_world("cache_open", CACHE, 130.0)
	# open inventory/hud? press E again
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	info("take again")
	snap("done")
	finish()


func again() -> void:
	restore("done")
	tracker.update()
	info("loaded done")
	await enter(W05, "from_W04")
	await walk(W05_TO_CACHE, "W05")
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	info("re-enter, press E")
	# leave and come back
	await enter(W04, "from_W05")
	await enter(W05, "from_W04")
	save.save_game()
	save.load_game()
	tracker.update()
	await walk(W05_TO_CACHE, "W05")
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	info("after reload + re-enter")
	say("marks still inspectable? interactables W05=%s" % str(cur().interactables.map(func(i): return i.id)))
	await walk(W05_TO_LENS, "W05")
	await tap(KEY_E)
	await wait(0.3)
	await read_dialogue(20.0)
	info("lens re-view after completion")
	await shot("lens_after")
	await crop_world("lens_after_crop", LENS)
	finish()


func mid() -> void:
	await to_cache_from_snap()
	await open_puzzle()
	await tap(KEY_1)
	await tap(KEY_2)
	say("two placed -> slots=%s" % str(screen()._slots))
	await tap(KEY_ESCAPE)
	say("saved arrangement: " + str(world().get("puzzles", {})))
	await walk([Vector2(1165, 330), Vector2(1000, 420), Vector2(830, 440)], "W05")
	await enter(W04, "from_W05")
	await enter(W05, "from_W04")
	save.save_game()
	save.load_game()
	await walk(W05_TO_CACHE, "W05")
	await open_puzzle()
	say("reopened after leave+reload -> slots=%s" % str(screen()._slots))
	await tap(KEY_ESCAPE)
	finish()


func probe() -> void:
	restore("marks")
	tracker.update()
	await enter(W04, "from_W03")
	await walk([Vector2(250, 790), Vector2(400, 690), Vector2(520, 625), Vector2(590, 580), Vector2(592, 450)], "W04")
	say("at (%d,%d)" % [ppos().x, ppos().y])
	for target in [Vector2(580, 340), Vector2(556, 331), Vector2(553, 331), Vector2(551, 331), Vector2(549, 331), Vector2(545, 331)]:
		await key_walk(target, 6.0, 4.0)
		say("target (%d,%d) -> pos (%d,%d) prompt=[%s]" % [target.x, target.y, ppos().x, ppos().y, prompt_text()])
	finish()


func dbg() -> void:
	OS.set_environment("WOODLAND_DEBUG", "1")
	start_state()
	for spec in [[W03, "from_W01", "w03"], [W04, "from_W03", "w04"], [W05, "from_W04", "w05"]]:
		await enter(spec[0], spec[1])
		await shot("overlay_" + spec[2])
	finish()


func pocket() -> void:
	start_state()
	await enter(W03, "from_W01")
	await click_go(Vector2(1260, 330), "path mid")
	await click_go(Vector2(1415, 217), "path near pocket")
	await click_go(Vector2(1381, 153), "pocket")
	for t in [Vector2(1500, 150), Vector2(1420, 215), Vector2(1500, 190), Vector2(1560, 120)]:
		await click_world(t)
		for i in 6:
			await wait(0.5)
			say("  target %s t=%.1f pos=(%d,%d) walking=%s" % [str(t), i * 0.5, ppos().x, ppos().y, str(cur().click_walker.is_walking())])
	finish()


func step_title() -> String:
	return "%s | %s" % [str(tracker.current_step().get("title", "")), tracker._fill(str(tracker.current_step().get("description", "")))]


func live_after_solve() -> void:
	await wait(2.0)
	say("LIVE after solve: panel[%s] tracker_step[%s]" % [objective(), step_title()])
	await shot("live_after_solve")
	notes.clear()
	say("prompt at cache: [%s]" % prompt_text())
	await tap(KEY_E)
	await wait(0.5)
	say("E at solved cache: dialogue=%s screen_open=%s" % [str(dialogue_open()), str(root.get_node("/root/HudEvents").screen_open)])
	await shot("take_dialogue")
	await read_dialogue(40.0)
	await wait(1.5)
	info("after take (live)")
	say("NOTES: " + str(notes))
	say("LIVE after take: panel[%s] tracker_step[%s] active=%s" % [objective(), step_title(), tracker.active_mission()])
	await shot("after_take_live")
	await crop_world("cache_open_live", CACHE, 130.0)
	say("inventory: " + str(save.state.inventory))
	say("journal/clue check: completed=%s" % str(save.state.completed_missions))
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	info("take again (live)")
	snap("done")
	finish()


func lens2() -> void:
	restore("done")
	tracker.update()
	await enter(W05, "from_W04")
	await walk(W05_TO_LENS, "W05")
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	info("lens re-view after completion")
	await shot("lens_after_full")
	await enter(W03, "from_W01")
	await walk(W03_ROUTE, "W03")
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	await shot("leaf_after_full")
	await enter(W04, "from_W03")
	await walk(W04_ROUTE, "W04")
	await key_walk(Vector2(555, 331), 3.0, 3.0)
	await tap(KEY_E)
	await wait(0.4)
	await read_dialogue(20.0)
	await shot("fence_after_full")
	info("end")
	finish()


func cprobe() -> void:
	start_state()
	await enter(W03, "from_W01")
	for t in [Vector2(700, 540), Vector2(1000, 370), Vector2(1350, 290), Vector2(1490, 350), Vector2(1520, 470), LEAF]:
		if t == Vector2(700, 540) or t == Vector2(1000, 370):
			continue
		await click_world(t)
		var line := ""
		for i in 16:
			await wait(0.5)
			line += "(%d,%d)%s " % [ppos().x, ppos().y, "w" if cur().click_walker.is_walking() else "."]
		say("CPROBE target %s screen %s: %s prompt=[%s]" % [str(t), str(w2s(t)), line, prompt_text()])
	finish()


func cprobe2() -> void:
	start_state()
	await enter(W03, "from_W01")
	await key_walk(Vector2(1350, 290), 10.0, 40.0)
	await click_world(Vector2(1520, 470))
	await wait(6.0)
	say("C2 after click pos=(%d,%d) prompt=[%s] walking=%s" % [ppos().x, ppos().y, prompt_text(), str(cur().click_walker.is_walking())])
	await tap(KEY_E)
	await wait(0.5)
	say("C2 E right after click-arrival: dialogue=%s flag=%s" % [dialogue_open(), str(world().get("trail_symbol_leaf_seen", false))])
	await shot("c2_click_arrival")
	await hold_keys([KEY_A], 0.15)
	await wait(0.3)
	say("C2 after A nudge pos=(%d,%d) prompt=[%s]" % [ppos().x, ppos().y, prompt_text()])
	await hold_keys([KEY_D], 0.2)
	await wait(0.3)
	say("C2 after D nudge pos=(%d,%d) prompt=[%s]" % [ppos().x, ppos().y, prompt_text()])
	await tap(KEY_E)
	await wait(0.5)
	say("C2 E: dialogue=%s flag=%s" % [dialogue_open(), str(world().get("trail_symbol_leaf_seen", false))])
	finish()
