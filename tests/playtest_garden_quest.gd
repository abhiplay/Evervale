extends "res://tests/playtest_lib.gd"
## QA playtest driver for A Garden of Our Own. Usage: -s res://tests/playtest_garden_quest.gd -- <phase>
## Phases are separate sessions that continue from the saved test state (user://evervale_test_save.json).

const HOME := "res://scenes/ExteriorHome.tscn"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else "p1"
	prefix = phase
	await boot()
	call(phase)


func p0() -> void:
	## Plumbing probe.
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await shot("start")
	var s = cur()
	say("interactables: " + str(s.interactables))
	say("player scale/pos " + str(s.player.position))
	say("canvas xform " + str(root.get_canvas_transform()) + " win " + str(root.size))
	# click test: click to walk
	await click_world(Vector2(748, 695))
	say("mouse global " + str(s.get_global_mouse_position()) + " vp mouse " + str(root.get_mouse_position()) + " walking " + str(s.click_walker.is_walking()) + " path " + str(s.click_walker._path))
	await wait(3.0)
	say(state_line())
	await shot("after_click_walk")
	finish()


func pm() -> void:
	await boot()
	settled()
	save.state.pending_spawn = "from_map"
	await go_scene(HOME)
	var s = cur()
	say("vp mouse start " + str(root.get_mouse_position()) + " win mouse " + str(DisplayServer.mouse_get_position()) + " winpos " + str(DisplayServer.window_get_position()) + " size " + str(DisplayServer.window_get_size()))
	mouse_move(Vector2(300, 200))
	await wait(0.2)
	say("after move: " + str(root.get_mouse_position()))
	var e := InputEventMouseMotion.new()
	e.position = Vector2(300, 200)
	e.global_position = Vector2(300, 200)
	e.relative = Vector2(5, 0)
	Input.parse_input_event(e)
	await wait(0.2)
	say("after move w/ relative: " + str(root.get_mouse_position()))
	root.warp_mouse(Vector2(300, 200))
	await wait(0.2)
	say("after warp: " + str(root.get_mouse_position()))
	finish()


func p1() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await shot("garden_start")
	say("OBJ " + objective())
	# a first-time player clicks the dry plot (sprite centre)
	await click_walk(Vector2(530, 590))
	say(state_line())
	await shot("at_plot_prompt")
	if not dialogue_open():
		await tap(KEY_E)
	await wait(0.3)
	await shot("watering_dialogue")
	await read_dialogue()
	await wait(2.0)
	await shot("plot_watered_sprout")
	say("OBJ " + objective() + " flag " + str(world().get("garden_plot_watered")))
	# go in the house: click the door
	await click_walk(Vector2(748, 330))
	await wait(1.5)
	say(state_line())
	await shot("after_door_click")
	var s = cur()
	say("EXITS " + str(s.EXITS) + " INTERACT " + str(s.interactables))
	finish()


func enter_scene_as_saved(path: String, spawn: String) -> void:
	save.state.pending_spawn = spawn
	await go_scene(path)


func p2() -> void:
	await enter_scene_as_saved("res://scenes/HomeFloor1.tscn", "from_exterior")
	await shot("floor1")
	await click_walk(Vector2(1045, 505))
	await wait(1.5)
	say(state_line())
	await shot("bedroom_arrival")
	var s = cur()
	say("bedroom interactables " + str(s.interactables))
	# walk to the bed
	await click_walk(Vector2(720, 720))
	await wait(0.5)
	say(state_line())
	await shot("at_bed")
	if not dialogue_open() and s.scripted == false:
		await tap(KEY_E)
	# watch the fade
	for i in 8:
		await wait(0.7)
		await shot("sleep_fade_%d" % i)
	say(state_line())
	await read_dialogue()
	say("flag given " + str(world().get("garden_quest_given")) + " day " + str(save.state.day))
	say("OBJ " + objective())
	await wait(1.0)
	await shot("after_morning")
	finish()


func p3() -> void:
	await enter_scene_as_saved("res://scenes/BedroomUpstairs.tscn", "from_stairs")
	await click_walk(Vector2(280, 985))
	await wait(1.5)
	await wait_scene("res://scenes/HomeFloor1.tscn")
	await click_walk(Vector2(725, 980))
	await wait(1.5)
	await wait_scene("res://scenes/ExteriorHome.tscn")
	await shot("garden_day2")
	say("garden interactables " + str(cur().interactables))
	await click_walk(Vector2(755, 880))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await shot("map_arrive")
	var m = cur()
	say("MAP player " + str(m.player.position) + " marked " + str(m.marked))
	for z in m.zones:
		say("  zone %s centre %s radius %s scene=%s unlocked=%s" % [z.id, m._zone_centre(z), z.radius, str(z.scene).get_file(), m.is_unlocked(z.id)])
	say("OBJ " + objective())
	finish()


func map_click_place(id: String, timeout: float = 40.0) -> bool:
	var m = cur()
	var z: Dictionary = m.zone_by_id(id)
	var target: Vector2 = m._zone_centre(z)
	var t := 0.0
	var clicks := 0
	while t < timeout and cur() == m and is_instance_valid(m) and not m.transitioning:
		# click the target if it is on screen, else the farthest on-screen point along the route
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


func p4() -> void:
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	var m = cur()
	say("map start pos " + str(m.player.position))
	# click the Town Square gate on the road
	await click_world(m._zone_centre(m.zone_by_id("town_square")))
	for i in 12:
		await wait(1.0)
		if i == 3:
			await shot("map_walking")
		if cur() != m or m.transitioning:
			break
	say(state_line())
	await wait(1.5)
	await wait_scene("res://scenes/TownSquare.tscn")
	await shot("square_arrive")
	var t = cur()
	for it in t.interactables:
		say("  sq interactable " + str(it.get("id")) + " " + str(it.get("pos")) + " label=" + str(it.get("label")) + " flag=" + str(it.get("flag", "")))
	finish()


func p5() -> void:
	await enter_scene_as_saved("res://scenes/TownSquare.tscn", "")
	var t = cur()
	await mouse_move(w2s(Vector2(760, 500)))
	await shot("hover_henry")
	await click_walk(Vector2(760, 500))
	await wait(0.5)
	say(state_line())
	await shot("henry_talk_start")
	await read_dialogue(60.0, true)
	say("henry_shed_told " + str(world().get("henry_shed_told")) + " OBJ " + objective())
	await wait(2.5)
	await shot("after_henry")
	# flower map markers: go to map via gate
	await click_walk(Vector2(750, 725))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	var m = cur()
	say("marked " + str(m.marked))
	await shot("map_after_henry")
	finish()


func p6() -> void:
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	var m = cur()
	say("map start " + str(m.player.position))
	var went := await map_click_place("forest", 60.0)
	say("left map: " + str(went) + " " + state_line())
	await wait_scene("res://scenes/Forest.tscn")
	await shot("forest_arrive")
	var f = cur()
	say("forest interactables: " + str(f.interactables))
	for pid in ["wildflower_bluebell", "wildflower_daisy", "wildflower_lavender"]:
		var patch: Dictionary = {}
		for item in f.interactables:
			if item.get("id", "") == pid:
				patch = item
		if patch.is_empty():
			say("NO interactable for " + pid)
			continue
		var pos: Vector2 = patch.pos
		await click_walk(pos + Vector2(0, -30))
		await wait(0.4)
		say("at " + pid + " " + state_line())
		await shot("at_" + pid)
		if not dialogue_open():
			await tap(KEY_E)
		await wait(0.5)
		await shot("picked_" + pid)
		await read_dialogue(30.0)
		say("OBJ " + objective() + " inv " + str(save.state.inventory))
	await shot("forest_done")
	finish()


func p7() -> void:
	await enter_scene_as_saved("res://scenes/Forest.tscn", "from_map")
	await click_walk(Vector2(775, 928))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	var m = cur()
	say("map after forest " + str(m.player.position) + " marked " + str(m.marked))
	await shot("map_marked_garden")
	var went := await map_click_place("greenhouse", 60.0)
	await wait_scene("res://scenes/CommunityGarden.tscn")
	await shot("garden_arrive")
	var g = cur()
	say("garden interactables: " + str(g.interactables))
	# a first-time player clicks the shed
	await click_world(Vector2(1230, 250))
	for i in 24:
		await wait(0.5)
		if i % 4 == 2:
			await shot("walk_to_shed_%d" % i)
		if dialogue_open():
			break
	say("after walking: " + state_line())
	await shot("mud_start")
	await read_dialogue(40.0)
	await wait(1.0)
	say("after start lines: " + state_line() + " mud_seen " + str(world().get("mud_seen")))
	await shot("mud_after_start")
	say("interactables now: " + str(g.interactables))
	finish()


func p8() -> void:
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	var g = cur()
	say("mud state: seen=" + str(world().get("mud_seen")) + " done=" + str(world().get("mud_event_done")) + " shed_opened=" + str(world().get("shed_opened")))
	await shot("garden_reenter")
	for thing in [["footprints", Vector2(1150, 420)], ["fabric", Vector2(1060, 305)], ["tree", Vector2(1440, 335)]]:
		await click_walk(thing[1])
		await wait(0.4)
		say("near " + thing[0] + ": " + state_line())
		await shot("near_" + thing[0])
		if not dialogue_open():
			await tap(KEY_E)
		await wait(0.6)
		await shot("inspect_" + thing[0])
		await read_dialogue(30.0, true)
		say("seen " + str(world().get("mud_seen")) + " clues " + str(save.state.collected_clues) + " done " + str(world().get("mud_event_done")))
	await wait(2.0)
	await shot("mud_all_done")
	# Journal via the HUD button
	await click(Vector2(676, 43))
	await wait(0.8)
	await shot("journal_open")
	say("journal visible " + str(hud().journal.visible))
	finish()


func p9() -> void:
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	var g = cur()
	# first close nothing; try a click directly on the tree interactable foot point
	await click_walk(Vector2(1380, 352))
	say("after click on tree foot: " + state_line() + " walking=" + str(g.click_walker.is_walking()))
	await click_walk(Vector2(1230, 340))
	say("at shed front: " + state_line())
	await key_walk(Vector2(1380, 352), 14.0, 8.0)
	say("after keys toward tree: " + state_line())
	await shot("keys_toward_tree")
	await click_walk(Vector2(1440, 335))
	say("after click on glint: " + state_line())
	for off in [Vector2(-60, 0), Vector2(0, 60), Vector2(-40, 40)]:
		await click_walk(Vector2(1380, 352) + off)
		say("click offset %s -> %s" % [str(off), state_line()])
	finish()


func p10() -> void:
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	say("mud flags seen=" + str(world().get("mud_seen")) + " done=" + str(world().get("mud_event_done")) + " clues=" + str(save.state.collected_clues))
	# open the journal with J, read cards
	await tap(KEY_J)
	await wait(0.6)
	await shot("journal_J_all")
	var j = hud().journal
	say("journal visible via J: " + str(j.visible))
	await click(Vector2(256, 296))
	await shot("journal_card3")
	await tap(KEY_ESCAPE)
	await wait(0.5)
	say("journal after Esc visible: " + str(j.visible))
	if j.visible:
		await click(Vector2(832, 62))
		say("after close button: " + str(j.visible))
	# leave by the gate
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await shot("map_after_can")
	var m = cur()
	say("marked after can " + str(m.marked) + " OBJ " + objective())
	var went := await map_click_place("home", 60.0)
	await wait_scene("res://scenes/ExteriorHome.tscn")
	await shot("home_decorate_start")
	var h = cur()
	say("home interactables " + str(h.interactables))
	finish()


func p11() -> void:
	await enter_scene_as_saved("res://scenes/ExteriorHome.tscn", "from_map")
	var h = cur()
	await shot("decorate_before")
	var hs := Vector2(440, 440)
	for sid in [["1", Vector2(440, 470)], ["2", Vector2(400, 570)], ["3", Vector2(450, 670)]]:
		await click_walk(sid[1])
		await wait(0.6)
		say("at socket " + sid[0] + ": " + state_line())
		await shot("socket_%s_prompt" % sid[0])
		await read_dialogue(40.0, false)
		await wait(1.0)
		await shot("socket_%s_done" % sid[0])
		say("sockets " + str(world().get("garden_sockets")) + " OBJ " + objective())
	for i in 12:
		await wait(1.0)
		if dialogue_open():
			await read_dialogue(40.0, false)
		if i == 3:
			await shot("finale_%d" % i)
	await wait(2.0)
	await shot("finale_end")
	say("decorated " + str(world().get("garden_decorated")) + " trust " + str(save.state.character_trust) + " completed " + str(save.state.completed_missions) + " OBJ " + objective())
	say("hud objective visible? " + str(hud().objective_panel.visible))
	await click_walk(Vector2(600, 760))
	await shot("finale_walk_coco")
	finish()


func p12() -> void:
	await enter_scene_as_saved("res://scenes/ExteriorHome.tscn", "from_map")
	await click(Vector2(676, 43))
	await wait(0.8)
	await shot("journal_final_first")
	await click(Vector2(256, 220))
	await wait(0.4)
	await shot("journal_card2")
	await click(Vector2(256, 296))
	await wait(0.4)
	await shot("journal_card3")
	say("J while open -> closes? ")
	await tap(KEY_J)
	await wait(0.5)
	say("journal visible after J: " + str(hud().journal.visible))
	await click(Vector2(676, 43))
	await wait(0.5)
	await tap(KEY_ESCAPE)
	await wait(0.5)
	say("journal visible after Esc: " + str(hud().journal.visible))
	await tap(KEY_I)
	await wait(0.6)
	await shot("inventory_final")
	say("inventory visible: " + str(hud().inventory.visible))
	await tap(KEY_ESCAPE)
	await wait(0.5)
	say("inv after esc " + str(hud().inventory.visible))
	await click(Vector2(832, 43))   # Map button
	await wait(0.8)
	await shot("map_button_in_garden")
	await click(Vector2(910, 43))   # Settings
	await wait(0.8)
	await shot("settings_button")
	# go to the world map
	await click_walk(Vector2(755, 880))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	var m = cur()
	say("final map marked " + str(m.marked) + " OBJ " + objective())
	await shot("map_final")
	finish()


func push(label: String, start: Vector2, keys: Array, secs: float) -> void:
	var s = cur()
	s.player.position = start   # placing the tester only for wall probing (no quest state touched)
	await wait(0.2)
	await hold_keys(keys, secs)
	await wait(0.15)
	say("PUSH %s from %s -> %s" % [label, str(start), str(s.player.position)])
	await shot("push_" + label)


func b1() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	var s = cur()
	say("image size " + str(s.IMAGE_SIZE))
	# walk the border: west fence, north (house), east fence, south wall, tree, bench, bird bath, grill, pergola
	await push("west_fence", Vector2(300, 800), [KEY_A], 3.0)
	await push("west_north", Vector2(100, 700), [KEY_W], 4.0)
	await push("south_wall_left", Vector2(300, 780), [KEY_S], 3.0)
	await push("south_wall_right", Vector2(1100, 780), [KEY_S], 3.0)
	await push("east_fence", Vector2(1100, 700), [KEY_D], 4.0)
	await push("east_north", Vector2(1300, 700), [KEY_W], 4.0)
	await push("tree", Vector2(1150, 500), [KEY_D, KEY_S], 3.0)
	await push("bench_from_left", Vector2(1000, 700), [KEY_D], 2.5)
	await push("birdbath_from_left", Vector2(1250, 740), [KEY_D], 2.5)
	await push("grill", Vector2(300, 600), [KEY_A], 3.0)
	await push("pergola_table", Vector2(300, 560), [KEY_A, KEY_W], 3.0)
	await push("house_front_left", Vector2(400, 700), [KEY_W], 4.0)
	await push("house_front_right", Vector2(1000, 600), [KEY_W], 4.0)
	await push("planter_plot", Vector2(530, 760), [KEY_W], 3.0)
	await push("gate_posts_left", Vector2(600, 780), [KEY_D, KEY_S], 3.0)
	finish()


func to_bedroom_from_garden() -> void:
	await click_walk(Vector2(748, 330))
	await wait(1.2)
	await wait_scene("res://scenes/HomeFloor1.tscn")
	await click_walk(Vector2(1045, 505))
	await wait(1.2)
	await wait_scene("res://scenes/BedroomUpstairs.tscn")


func b2() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await to_bedroom_from_garden()
	var s = cur()
	# sleep early, then abuse the fade
	await click_walk(Vector2(720, 720))
	await wait(0.4)
	say("sleep started? scripted=" + str(s.scripted))
	await shot("early_sleep_t0")
	await tap(KEY_E, 0.05)
	await tap(KEY_E, 0.05)
	await click(Vector2(480, 300))
	await click(Vector2(676, 43))     # Journal button during night tint
	await wait(0.3)
	say("journal visible during fade: " + str(hud().journal.visible))
	await shot("journal_in_fade")
	await tap(KEY_ESCAPE)
	await tap(KEY_I)
	await wait(0.3)
	say("inventory visible during fade: " + str(hud().inventory.visible))
	await shot("inventory_in_fade")
	await tap(KEY_ESCAPE)
	await click(Vector2(480, 300))
	for i in 12:
		await wait(0.6)
		if dialogue_open():
			break
	say("after fade: " + state_line() + " scripted=" + str(s.scripted))
	await shot("early_sleep_morning")
	await read_dialogue(20.0)
	say("night1: day=" + str(save.state.day) + " given=" + str(world().get("garden_quest_given")) + " OBJ " + objective())
	# mash E at the bed again: sleep again straight away, three times
	for n in 3:
		await click_walk(Vector2(720, 720))
		await wait(0.2)
		if not s.scripted:
			await tap(KEY_E)
		for k in 14:
			await tap(KEY_E, 0.04)
			if dialogue_open():
				break
		await read_dialogue(20.0, false, 0.5)
		await wait(0.5)
		say("extra night %d: day=%s scripted=%s OBJ %s" % [n, str(save.state.day), str(s.scripted), objective()])
	await shot("after_multi_sleep")
	# can the bedroom be walked again? prompt?
	say(state_line())
	finish()


func to_map_from_garden() -> void:
	await click_walk(Vector2(755, 885))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")


func b3() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await to_map_from_garden()
	# 1. the shed before anything: Community Garden on day 1
	await map_click_place("greenhouse", 60.0)
	await wait_scene("res://scenes/CommunityGarden.tscn")
	var g = cur()
	await shot("early_garden_arrive")
	say("early garden interactables " + str(g.interactables))
	await click_walk(Vector2(1230, 250))
	await wait(0.6)
	say("early shed: " + state_line())
	await shot("early_shed_prompt")
	await read_dialogue(30.0, false, 0.8)
	say("early: mud_seen=" + str(world().get("mud_seen")) + " started=" + str(world().get("mud_event_started")) + " can=" + str(save.state.inventory.get("watering_can")) + " OBJ " + objective())
	await shot("early_shed_after")
	# 2. mud interactables before the quest
	say("garden interactables now " + str(g.interactables))
	# leave through the gate
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	# 3. Henry before Amelia asks
	await map_click_place("town_square", 60.0)
	await wait_scene("res://scenes/TownSquare.tscn")
	await click_walk(Vector2(760, 500))
	await wait(0.5)
	say("henry early: " + state_line())
	await read_dialogue(40.0, false, 0.8)
	say("henry early flag " + str(world().get("henry_shed_told")) + " OBJ " + objective())
	await shot("henry_early_after")
	await click_walk(Vector2(750, 725))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	say("map marked on day1: " + str((cur()).marked))
	await map_click_place("forest", 60.0)
	await wait_scene("res://scenes/Forest.tscn")
	await shot("forest_early")
	say("forest early interactables " + str(cur().interactables))
	finish()


func quick_day2() -> void:
	# play-through of the opening steps by clicking (water, sleep)
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await click_walk(Vector2(530, 590))
	await read_dialogue(30.0, false, 0.7)
	await wait(1.0)
	await to_bedroom_from_garden()
	await click_walk(Vector2(720, 720))
	for i in 40:
		await wait(0.5)
		if dialogue_open():
			break
	await read_dialogue(30.0, false, 0.7)
	await wait(0.5)
	say("quick_day2 done: day=%s given=%s OBJ %s" % [str(save.state.day), str(world().get("garden_quest_given")), objective()])


func b4() -> void:
	await quick_day2()
	await click_walk(Vector2(280, 985))
	await wait(1.2)
	await wait_scene("res://scenes/HomeFloor1.tscn")
	await click_walk(Vector2(725, 980))
	await wait(1.2)
	await wait_scene(HOME)
	# plant with no flowers
	await click_walk(Vector2(440, 470))
	await wait(0.5)
	say("plant w/o flowers: " + state_line() + " sockets=" + str(world().get("garden_sockets")))
	await shot("plant_no_flowers")
	await read_dialogue(20.0, false, 0.7)
	say("after: sockets=" + str(world().get("garden_sockets")) + " inv=" + str(save.state.inventory))
	await shot("plant_no_flowers_after")
	# talk to Henry with E mashing and clicks
	await click_walk(Vector2(755, 885))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	# non-road clicks and a gate click
	var m = cur()
	for p in [Vector2(450, 650), Vector2(1250, 450), Vector2(900, 820), Vector2(600, 150)]:
		await click_world(p)
		await wait(0.4)
		say("map click non-road %s -> walking=%s pos=%s" % [str(p), str(m.is_walking()), str(m.player.position)])
	await shot("map_after_nonroad_clicks")
	# click a gate to a place that is not built (lake) and a locked one
	await click_world(m._zone_centre(m.zone_by_id("lake")))
	await wait(0.5)
	await shot("map_click_lake")
	say("lake click: walking=" + str(m.is_walking()))
	for i in 25:
		await wait(1.0)
		if cur() != m or not m.is_walking():
			break
	say("after lake walk: " + str(m.player.position) + " " + str(cur() == m))
	await shot("map_lake_gate")
	finish()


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


func b5() -> void:
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	await map_click_place("town_square", 60.0)
	await wait_scene("res://scenes/TownSquare.tscn")
	# stand in the square gate: walk onto it with keys and watch
	await click_walk(Vector2(760, 500))
	await wait(0.2)
	# mash E while Henry talks: very fast
	say("mash at start: dlg=" + str(dialogue_open()))
	var pages := await mash_dialogue(30, 0.06)
	say("fast mash saw %d distinct pages; henry flag=%s OBJ %s" % [pages, str(world().get("henry_shed_told")), objective()])
	await wait(1.0)
	await shot("after_mash_henry")
	# talk to Henry again: should be gone/changed
	await click_walk(Vector2(760, 500))
	await wait(0.6)
	say("henry again: dlg=" + str(dialogue_open()) + " " + dialogue_text())
	await read_dialogue(20.0, false, 0.8)
	# click on a dialogue while the scene fades: click the gate and spam clicks
	await click_walk(Vector2(750, 725))
	for i in 6:
		await click(Vector2(300 + i * 60, 300))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await map_click_place("greenhouse", 60.0)
	await wait_scene("res://scenes/CommunityGarden.tscn")
	var g = cur()
	# approach the shed zone without clicking the shed
	await click_walk(Vector2(1150, 340))
	await wait(0.5)
	say("zone entered: " + state_line())
	await shot("mud_intro_noshed")
	await read_dialogue(30.0, false, 0.8)
	say("intro done: seen=" + str(world().get("mud_seen")) + " started=" + str(world().get("mud_event_started")) + " done=" + str(world().get("mud_event_done")) + " OBJ " + objective())
	await shot("mud_after_intro")
	# inspect one clue, then LEAVE mid-event
	await click_walk(Vector2(1150, 420))
	await read_dialogue(20.0, false, 0.8)
	say("one clue: seen=" + str(world().get("mud_seen")))
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await map_click_place("greenhouse", 60.0)
	await wait_scene("res://scenes/CommunityGarden.tscn")
	await shot("garden_back")
	say("back: " + state_line() + " interactables " + str(cur().interactables.size()))
	await click_walk(Vector2(1150, 340))
	await wait(0.6)
	say("re-approach: dlg=" + str(dialogue_open()) + " " + dialogue_text())
	await shot("mud_reapproach")
	await read_dialogue(20.0, false, 0.8)
	say("seen=" + str(world().get("mud_seen")) + " done=" + str(world().get("mud_event_done")))
	finish()


func b6() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await click_walk(Vector2(530, 590))
	await read_dialogue(30.0, false, 0.7)
	await wait(1.0)
	await to_bedroom_from_garden()
	var s = cur()
	await click_walk(Vector2(720, 720))
	var shown := []
	var t := 0.0
	# mash E and click for the whole night, like an impatient player
	while t < 16.0:
		key_down(KEY_E)
		await wait(0.05)
		key_up(KEY_E)
		await click(Vector2(480, 270))
		t += 0.5
		if dialogue_open():
			var tx := dialogue_text()
			if not shown.has(tx):
				shown.append(tx)
				say("  mash-saw: " + tx)
	say("mash night: pages seen=%d given=%s day=%s scripted=%s" % [shown.size(), str(world().get("garden_quest_given")), str(save.state.day), str(s.scripted)])
	await shot("mash_night_end")
	say("OBJ " + objective())
	finish()


func b7() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await click_walk(Vector2(530, 590))
	await read_dialogue(30.0, false, 0.7)
	await wait(1.0)
	await to_bedroom_from_garden()
	var s = cur()
	await click_walk(Vector2(720, 720))
	await wait(1.0)
	await click(Vector2(676, 43))
	await wait(0.5)
	say("journal during night tint: " + str(hud().journal.visible))
	# stay in the Journal through the whole fade and the morning line
	await wait(7.0)
	say("still in journal: dialogue_open=%s day=%s scripted=%s given=%s" % [str(dialogue_open()), str(save.state.day), str(s.scripted), str(world().get("garden_quest_given"))])
	await shot("journal_through_morning")
	await click(Vector2(832, 62))
	await wait(0.6)
	say("closed journal: visible=%s dlg=%s %s" % [str(hud().journal.visible), str(dialogue_open()), dialogue_text()])
	await shot("after_journal_close")
	# keys during the dialogue: I, J, M, WASD
	if dialogue_open():
		await tap(KEY_I)
		say("I during dialogue: inventory visible=" + str(hud().inventory.visible))
		await tap(KEY_J)
		say("J during dialogue: journal visible=" + str(hud().journal.visible))
		await hold_keys([KEY_A], 1.0)
		say("pos after A during dialogue " + str(s.player.position))
		await shot("keys_during_dialogue")
	await read_dialogue(30.0, false, 0.8)
	say("end: given=%s day=%s OBJ %s" % [str(world().get("garden_quest_given")), str(save.state.day), objective()])
	finish()


func b8() -> void:
	await enter_scene_as_saved("res://scenes/Forest.tscn", "from_map")
	var f = cur()
	# click exactly on the sparkles
	for glint in [Vector2(560, 391), Vector2(1030, 338), Vector2(480, 334)]:
		var before: Vector2 = f.player.position
		await click_walk(glint)
		say("forest glint click %s: moved %s -> %s picked=%s" % [str(glint), str(before), str(f.player.position), str(world().get("garden_flowers"))])
	await shot("forest_after_glint_clicks")
	# forest walls
	await push("forest_west", Vector2(300, 700), [KEY_A], 2.5)
	await push("forest_north", Vector2(790, 600), [KEY_W], 5.0)
	await push("forest_east", Vector2(900, 400), [KEY_D], 4.0)
	# garden pushes
	await enter_scene_as_saved("res://scenes/CommunityGarden.tscn", "from_map")
	await push("cg_west", Vector2(500, 600), [KEY_A], 3.0)
	await push("cg_bed_left", Vector2(500, 400), [KEY_A], 3.0)
	await push("cg_east", Vector2(1100, 600), [KEY_D], 4.0)
	await push("cg_shed_wall", Vector2(1230, 450), [KEY_W], 3.0)
	await push("cg_shed_left", Vector2(1150, 250), [KEY_D], 3.0)
	await push("cg_barrel", Vector2(1450, 300), [KEY_W], 3.0)
	await push("cg_cart", Vector2(1300, 650), [KEY_D], 3.0)
	await push("cg_fence_left", Vector2(500, 880), [KEY_S], 3.0)
	await push("cg_north_path", Vector2(800, 500), [KEY_W], 5.0)
	finish()
