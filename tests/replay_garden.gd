extends "res://tests/replay_lib.gd"
## QA regression replay of A Garden of Our Own / Something in the Mud. Usage: -s res://tests/replay_garden.gd -- <phase>
## Real simulated input only. Reads state to decide what to press and to log; never sets quest state. The one exception is
## push-style probes that are not used here. Phases are separate sessions; branch points are save-file snapshots.

const HOME := "res://scenes/ExteriorHome.tscn"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else "r1"
	prefix = phase
	DirAccess.remove_absolute(OUT + prefix + "_log.txt")
	await boot()
	call(phase)


func enter_scene_as_saved(path: String, spawn: String) -> void:
	save.state.pending_spawn = spawn
	await go_scene(path)


func to_bedroom_from_garden() -> void:
	await click_walk(Vector2(748, 330))
	await wait(1.2)
	await wait_scene("res://scenes/HomeFloor1.tscn")
	await click_walk(Vector2(1045, 505))
	await wait(1.2)
	await wait_scene("res://scenes/BedroomUpstairs.tscn")


func to_map_from_garden() -> void:
	await click_walk(Vector2(755, 885))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")


func map_click_place(id: String, timeout: float = 40.0) -> bool:
	var m = cur()
	var z: Dictionary = m.zone_by_id(id)
	var target: Vector2 = m._zone_centre(z)
	var t := 0.0
	var clicks := 0
	while t < timeout and cur() == m and is_instance_valid(m) and not m.transitioning:
		var spot := target
		var sp := w2s(spot)
		if m.is_walking() == false or clicks == 0:
			if sp.x < 5 or sp.y < 5 or sp.x > 955 or sp.y > 535:
				var r = m.road_graph.route(m.player.position, target)
				for p in r.points:
					var q := w2s(p)
					if q.x > 20 and q.y > 20 and q.x < 940 and q.y < 520:
						spot = p
			await click_world(spot)
			clicks += 1
		await wait(0.5)
		t += 0.5
	await wait(1.2)
	return cur() != m


func mash_dialogue(taps: int, gap: float) -> int:
	var seen: Array = []
	for i in taps:
		if not dialogue_open():
			break
		var t := dialogue_text()
		if not seen.has(t):
			seen.append(t)
		key_down(KEY_E)
		await wait(gap)
		key_up(KEY_E)
		await wait(gap)
	return seen.size()


func interactables_summary() -> String:
	var out := []
	for it in cur().interactables:
		out.append("%s(%s)" % [str(it.get("id")), str(it.get("label"))])
	return ", ".join(out)


func sleep_at_bed(mash := false) -> void:
	var s = cur()
	await click_walk(Vector2(720, 720))
	await wait(0.4)
	say("at bed: " + state_line() + " scripted=" + str(s.scripted))
	if not s.scripted:
		await tap(KEY_E)
	await shot("sleep_start")
	if not mash:
		for k in 6:
			await wait(0.35)
			await shot("fade_%d" % k)
	var seen: Array = []
	var t := 0.0
	var day0 = save.state.day
	while t < 40.0:
		if mash:
			key_down(KEY_E)
			await wait(0.05)
			key_up(KEY_E)
			await wait(0.05)
			t += 0.1
		else:
			await wait(0.5)
			t += 0.5
		if dialogue_open():
			var tx := dialogue_text()
			if not seen.has(tx):
				seen.append(tx)
				say("  night/morning line: " + tx)
				if seen.size() == 1:
					await shot("morning_first_line")
			if not mash:
				await tap(KEY_E)
		elif not s.scripted and seen.size() > 0:
			break
	await wait(1.0)
	say("night done: day %s -> %s, pages seen %d, scripted=%s, given=%s" % [str(day0), str(save.state.day), seen.size(), str(s.scripted), str(world().get("garden_quest_given"))])


# ------------------------------------------------------------------ phases

## Water the plot, sleep (mashing E through the morning line), check the day-2 garden.
func r1() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await shot("garden_start")
	say("OBJ " + objective() + " | interactables: " + interactables_summary())
	await click_walk(Vector2(530, 590))
	say("at plot: " + state_line())
	await shot("at_plot")
	if not dialogue_open():
		await tap(KEY_E)
	await wait(0.3)
	await read_dialogue(30.0, false, 0.7)
	await wait(1.5)
	await shot("plot_watered")
	say("watered=%s OBJ %s" % [str(world().get("garden_plot_watered")), objective()])
	snap("day1_watered")
	await to_bedroom_from_garden()
	await shot("bedroom")
	await sleep_at_bed(true)
	await shot("after_morning_mash")
	say("OBJ " + objective())
	snap("day2_morning")
	# day-2 garden before the flowers are gathered (fix 11)
	await click_walk(Vector2(280, 985))
	await wait(1.2)
	await wait_scene("res://scenes/HomeFloor1.tscn")
	await click_walk(Vector2(725, 980))
	await wait(1.2)
	await wait_scene(HOME)
	await shot("garden_day2_before_flowers")
	say("FIX11 day2 garden interactables: " + interactables_summary())
	say("FIX11 flowers=" + str(world().get("garden_flowers")) + " OBJ " + objective())
	finish()


## Fix 8 part two: a later deliberate press at the bed sleeps again. Starts from the day-2 morning snapshot.
func r1b() -> void:
	restore("day2_morning")
	await enter_scene_as_saved("res://scenes/BedroomUpstairs.tscn", "from_stairs")
	var d0 = save.state.day
	await sleep_at_bed(false)
	say("FIX8b deliberate sleep: day %s -> %s" % [str(d0), str(save.state.day)])
	await shot("deliberate_second_sleep")
	finish()


## Henry: marker, talk twice, notices after the lines close.
func r2() -> void:
	restore("day2_morning")
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	var m = cur()
	say("map marked before Henry: " + str(m.marked) + " OBJ " + objective())
	await shot("map_before_henry")
	await map_click_place("town_square", 60.0)
	await wait_scene("res://scenes/TownSquare.tscn")
	var t = cur()
	await wait(1.0)
	await shot("square_marker_before")
	var pin = null
	for c in t.get_children():
		if c.get_script() != null and str(c.get_script().resource_path).ends_with("henry_shed_pin.gd"):
			pin = c
	say("FIX6 pin node found=%s marker_exists_before=%s" % [str(pin != null), str(pin != null and pin._marker != null)])
	await mouse_move(w2s(Vector2(760, 500)))
	await shot("hover_henry")
	await click_walk(Vector2(760, 500))
	await wait(0.5)
	say("henry: " + state_line())
	notes.clear()
	await read_dialogue(60.0, false, 0.9)
	say("dialogue closed. flag=%s OBJ %s" % [str(world().get("henry_shed_told")), objective()])
	await shot("right_after_henry_close")
	await wait(2.5)
	await shot("after_henry_later")
	say("FIX6 marker_exists_after=%s ; FIX9 notes after: %s ; OBJ %s" % [str(pin._marker != null), str(notes), objective()])
	snap("henry_told")
	# talk to Henry a second time in the same visit (fix 3)
	await click_walk(Vector2(760, 500))
	await wait(0.5)
	say("henry second talk start: dlg=" + str(dialogue_open()))
	var pages := await read_dialogue(40.0, false, 0.9)
	say("FIX3 second talk pages=%d" % pages)
	await shot("after_second_talk")
	finish()


## Forest flowers.
func r3() -> void:
	restore("henry_told")
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	var m = cur()
	say("map marked: " + str(m.marked) + " OBJ " + objective())
	await shot("map_after_henry")
	await map_click_place("forest", 60.0)
	await wait_scene("res://scenes/Forest.tscn")
	await shot("forest_arrive")
	var f = cur()
	for pid in ["wildflower_bluebell", "wildflower_daisy", "wildflower_lavender"]:
		var patch: Dictionary = {}
		for item in f.interactables:
			if item.get("id", "") == pid:
				patch = item
		if patch.is_empty():
			say("NO interactable for " + pid)
			continue
		await click_walk(patch.pos + Vector2(0, -30))
		await wait(0.4)
		say("at %s: %s" % [pid, state_line()])
		if not dialogue_open():
			await tap(KEY_E)
		await wait(0.5)
		await shot("picked_" + pid)
		await read_dialogue(30.0, false, 0.7)
		say("OBJ " + objective() + " inv " + str(save.state.inventory))
	await shot("forest_done")
	say("flowers_done=" + str(world().get("garden_flowers_done")))
	snap("flowers_done")
	# day-2 garden after the flowers (fix 11, other half)
	await click_walk(Vector2(775, 928))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await map_click_place("home", 60.0)
	await wait_scene(HOME)
	await shot("garden_after_flowers")
	say("FIX11 after flowers interactables: " + interactables_summary())
	finish()


## Fix 10 stage 1 and early shed: before Henry told (from the day-2 morning snapshot).
func r4a() -> void:
	restore("day2_morning")
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	var g = cur()
	await shot("garden_arrive_nohenry")
	await click_walk(Vector2(1230, 385))
	await wait(0.6)
	say("FIX10 stage1 (Henry not told) prompt=[%s] %s" % [prompt_text(), state_line()])
	await shot("prompt_stage1")
	await tap(KEY_E)
	await read_dialogue(30.0, false, 0.9)
	say("after: mud_started=%s can=%s OBJ %s" % [str(world().get("mud_started")), str(save.state.inventory.get("watering_can")), objective()])
	await shot("after_stage1_shed")
	finish()


## The Community Garden with Henry told: walk in from the gate, shed click, clues.
func r4() -> void:
	restore("flowers_done")
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	await shot("map_marked_garden")
	await map_click_place("greenhouse", 60.0)
	await wait_scene("res://scenes/CommunityGarden.tscn")
	var g = cur()
	await shot("garden_arrive")
	say("interactables " + interactables_summary())
	say("OBJ " + objective())
	# fix 2: click the shed from the gate; watch dialogue stacking
	await click_world(Vector2(1230, 250))
	var pages_seen: Array = []
	var openings := 0
	var was_open := false
	for i in 80:
		await wait(0.25)
		var o := dialogue_open()
		if o and not was_open:
			openings += 1
			say("dialogue opened (#%d): %s" % [openings, dialogue_text()])
			await shot("shed_click_dlg_%d" % openings)
		if o:
			var tx := dialogue_text()
			if not pages_seen.has(tx):
				pages_seen.append(tx)
				say("  page: " + tx)
		was_open = o
		if o and i % 6 == 5:
			await tap(KEY_E)
	say("FIX2 after shed click: openings=%d shed_opened=%s can=%s mud_started=%s mud_done=%s OBJ %s" % [openings, str(world().get("shed_opened")), str(save.state.inventory.get("watering_can")), str(world().get("mud_started")), str(world().get("mud_event_done")), objective()])
	await read_dialogue(30.0, false, 0.8)
	say("after dialogues: " + state_line())
	await shot("after_shed_click")
	say("prompt stage2 (event started, clues unseen): [%s] interactables=%s" % [prompt_text(), interactables_summary()])
	# J in the world with no dialogue (fix 4)
	var j = hud().journal
	await tap(KEY_J)
	await wait(0.6)
	say("FIX4 J open -> visible=%s" % str(j.visible))
	await shot("J_open")
	await tap(KEY_J)
	await wait(0.6)
	say("FIX4 J again -> visible=%s" % str(j.visible))
	snap("mud_started")
	# clicking the glints (fix 5): tree first
	for thing in [["tree", Vector2(1440, 335)], ["footprints", Vector2(1150, 420)], ["fabric", Vector2(1060, 305)]]:
		var before: Vector2 = g.player.position
		await click_walk(thing[1])
		await wait(0.5)
		say("FIX5 click glint %s %s: moved %s -> %s ; dlg=%s ; seen=%s" % [thing[0], str(thing[1]), str(before), str(g.player.position), str(dialogue_open()), str(world().get("mud_seen"))])
		if not dialogue_open():
			await shot("glint_%s_noopen" % thing[0])
			await tap(KEY_E)
			await wait(0.5)
		await shot("inspect_" + thing[0])
		await read_dialogue(30.0, false, 0.8)
		say("  seen=%s clues=%s done=%s can=%s OBJ %s" % [str(world().get("mud_seen")), str(save.state.collected_clues), str(world().get("mud_event_done")), str(save.state.inventory.get("watering_can")), objective()])
	await wait(2.0)
	await shot("mud_all_done")
	say("after 3 clues: shed_opened=%s can=%s OBJ %s" % [str(world().get("shed_opened")), str(save.state.inventory.get("watering_can")), objective()])
	snap("clues_done")
	# shed prompt stage 3 and opening
	await click_walk(Vector2(1230, 385))
	await wait(0.6)
	say("FIX10 stage3 prompt=[%s] %s" % [prompt_text(), state_line()])
	await shot("prompt_stage3")
	if not dialogue_open():
		await tap(KEY_E)
	await wait(0.5)
	await shot("shed_opening")
	await read_dialogue(30.0, false, 0.8)
	await wait(1.0)
	say("FIX2 after open: shed_opened=%s can=%s OBJ %s" % [str(world().get("shed_opened")), str(save.state.inventory.get("watering_can")), objective()])
	await shot("shed_opened")
	say("FIX10 stage4 prompt=[%s]" % prompt_text())
	if not dialogue_open():
		await tap(KEY_E)
	await wait(0.5)
	await read_dialogue(20.0, false, 0.8)
	say("second use: can=%s" % str(save.state.inventory.get("watering_can")))
	await shot("shed_second_use")
	snap("can_done")
	finish()


## Decorate and the finale.
func r5() -> void:
	restore("can_done")
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await shot("map_after_can")
	say("marked " + str(cur().marked) + " OBJ " + objective())
	await map_click_place("home", 60.0)
	await wait_scene(HOME)
	await shot("home_decorate_start")
	say("home interactables " + interactables_summary() + " OBJ " + objective())
	var last_sid := ""
	for sid in [["1", Vector2(440, 470)], ["2", Vector2(400, 570)], ["3", Vector2(450, 670)]]:
		await click_walk(sid[1])
		await wait(0.6)
		say("at socket %s: %s" % [sid[0], state_line()])
		await shot("socket_%s_prompt" % sid[0])
		if sid[0] == "3":
			notes.clear()
			await read_dialogue(60.0, false, 0.9)
			say("FIX1 dialogue just closed; notes so far: " + str(notes))
			await shot("finale_right_after_close")
			await wait(0.25)
			await shot("finale_after_close_250ms")
			await wait(1.0)
			await shot("finale_after_close_1s")
		else:
			await read_dialogue(40.0, false, 0.9)
			await wait(1.0)
			await shot("socket_%s_done" % sid[0])
		say("sockets " + str(world().get("garden_sockets")) + " OBJ " + objective())
	for i in 8:
		await wait(1.0)
		if dialogue_open():
			await read_dialogue(40.0, false, 0.9)
	await shot("finale_end")
	say("decorated=%s trust=%s completed=%s OBJ %s notes=%s" % [str(world().get("garden_decorated")), str(save.state.character_trust), str(save.state.completed_missions), objective(), str(notes)])
	snap("finale")
	await click_walk(Vector2(600, 760))
	await shot("finale_walk_coco")
	await click(Vector2(676, 43))
	await wait(0.8)
	await shot("journal_final")
	await tap(KEY_ESCAPE)
	await wait(0.4)
	await click_walk(Vector2(755, 880))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await shot("map_final")
	say("final map marked " + str(cur().marked) + " OBJ " + objective())
	finish()


func dbg1() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	var s = cur()
	var cp := w2s(Vector2(530, 590))
	await click_world(Vector2(530, 590))
	say("click at screen %s target %s mouseworld %s xform %s win %s camera %s" % [str(cp), str(s.click_walker.position), str(s.get_global_mouse_position()), str(root.get_canvas_transform()), str(root.size), str(s.camera.get_screen_center_position())])
	for i in 14:
		await wait(0.4)
		if cur() != s:
			say("scene changed")
			break
		say("pos %s walking=%s prompt=%s dlg=%s watered=%s scripted=%s" % [str(s.player.position), str(s.click_walker.is_walking()), prompt_text(), str(dialogue_open()), str(world().get("garden_plot_watered")), str(s.scripted)])
		if i == 8:
			await shot("dbg")
	finish()


## Fix 2 precisely (transitions of the dialogue at 50 ms), J during dialogue, leaving mid-event and returning.
func r4b() -> void:
	restore("flowers_done")
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	var g = cur()
	var j = hud().journal
	await click_world(Vector2(1230, 250))
	var was_open := false
	var last_txt := ""
	var t0 := Time.get_ticks_msec()
	var j_tested := false
	var pressed_at := -10.0
	for i in 600:
		await wait(0.05)
		var now := (Time.get_ticks_msec() - t0) / 1000.0
		var o := dialogue_open()
		if o != was_open:
			say("TRANSITION t=%.2f dialogue %s  (pos %s)" % [now, "OPENED" if o else "CLOSED", str(g.player.position)])
		if o:
			var tx := dialogue_text()
			if tx != last_txt:
				last_txt = tx
				pressed_at = now
				say("  page t=%.2f: %s" % [now, tx])
				if not j_tested:
					j_tested = true
					await tap(KEY_J)
					say("FIX4 J during dialogue -> journal visible=%s dialogue_still_open=%s" % [str(j.visible), str(dialogue_open())])
					await shot("J_during_dialogue")
			elif now - pressed_at > 1.4:
				await tap(KEY_E)
				pressed_at = now
		was_open = o
		if not o and not g.click_walker.is_walking() and now > 6.0:
			break
	say("end: " + state_line() + " mud_started=" + str(world().get("mud_started")))
	await shot("end_of_shed_click")
	# one clue, then leave mid-event and come back
	await click_walk(Vector2(1150, 420))
	await read_dialogue(20.0, false, 1.0)
	say("one clue: seen=" + str(world().get("mud_seen")))
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await map_click_place("greenhouse", 60.0)
	await wait_scene("res://scenes/CommunityGarden.tscn")
	await wait(1.0)
	g = cur()
	await shot("garden_back_mid_event")
	say("back mid-event: interactables " + interactables_summary())
	await click_walk(Vector2(1150, 340))
	await wait(1.0)
	say("re-approach: dlg=%s %s seen=%s" % [str(dialogue_open()), dialogue_text(), str(world().get("mud_seen"))])
	await shot("reapproach")
	await read_dialogue(20.0, false, 1.0)
	finish()


## Fix 1 at fine grain: plant all three, then screenshot every 0.2 s after the last line closes.
func r5b() -> void:
	restore("can_done")
	await enter_scene_as_saved(HOME, "from_map")
	for sid in [["1", Vector2(440, 470)], ["2", Vector2(400, 570)], ["3", Vector2(450, 670)]]:
		await click_walk(sid[1])
		await wait(0.6)
		if sid[0] != "3":
			await read_dialogue(40.0, false, 0.9)
			await wait(1.0)
		else:
			notes.clear()
			var closed_at := 0.0
			var was := false
			for i in 200:
				if dialogue_open():
					was = true
					await wait(1.0)
					await tap(KEY_E)
				else:
					if was:
						closed_at = Time.get_ticks_msec() / 1000.0
						break
					await wait(0.1)
			say("last dialogue closed at %.2f notes=%s" % [closed_at, str(notes)])
			for k in 8:
				await shot("t_%d_%03dms" % [k, int((Time.get_ticks_msec() / 1000.0 - closed_at) * 1000)])
				await wait(0.15)
	say("done: notes=" + str(notes) + " OBJ " + objective())
	finish()


## Save/quit/reload mid-quest, part 1: start the mud event, take one clue, then quit without any extra save.
func r6a() -> void:
	restore("flowers_done")
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	await click_walk(Vector2(1150, 340))
	await read_dialogue(30.0, false, 1.0)
	await click_walk(Vector2(1060, 305))
	await read_dialogue(30.0, false, 1.0)
	say("before quit: mud_started=%s seen=%s inv=%s day=%s OBJ %s pos=%s" % [str(world().get("mud_started")), str(world().get("mud_seen")), str(save.state.inventory), str(save.state.day), objective(), str(cur().player.position)])
	await shot("before_quit")
	finish()


## Part 2: a new process: StartScreen, real click on Continue.
func r6b() -> void:
	say("after reload (nothing restored): mud_started=%s seen=%s flowers_done=%s day=%s" % [str(world().get("mud_started")), str(world().get("mud_seen")), str(world().get("garden_flowers_done")), str(save.state.day)])
	await go_scene("res://scenes/StartScreen.tscn")
	await shot("start_screen")
	var s = cur()
	var b: Control = s._buttons["continue"]
	var c := b.get_global_rect().get_center()
	say("continue button centre " + str(c))
	await click(c)
	await wait(3.0)
	say("after Continue: " + state_line())
	await shot("after_continue")
	var sc = cur()
	if sc != null and sc.get("interactables") != null:
		say("interactables " + interactables_summary())
	say("OBJ " + objective() + " journal clues " + str(save.state.collected_clues) + " inv " + str(save.state.inventory))
	finish()


## Planting before the flowers: no sockets to click on day 2 (clicking where the stones will be).
func r7() -> void:
	restore("henry_told")
	await enter_scene_as_saved(HOME, "from_map")
	for spot in [Vector2(440, 470), Vector2(400, 570), Vector2(450, 670)]:
		await click_walk(spot)
		await wait(0.4)
		say("click %s: pos=%s dlg=%s prompt=[%s] sockets=%s" % [str(spot), str(cur().player.position), str(dialogue_open()), prompt_text(), str(world().get("garden_sockets"))])
	await shot("click_stones_before_flowers")
	say("interactables " + interactables_summary())
	# Coco follows? walk to the gate and shoot
	await click_walk(Vector2(750, 700))
	await wait(1.0)
	await shot("coco_follow")
	finish()
