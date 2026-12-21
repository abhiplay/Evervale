extends "res://tests/playtest_lib.gd"
## QA playtest driver: A Garden of Our Own finale -> The Forgotten Shed (EV-MQ-003). Real simulated key/mouse input only.
## Usage: -s res://tests/playtest_shed.gd -- <phase>   (phases: a b c  then  t1 t2 t3 t4). Needs a window. Branch points are save snapshots.

const HOME := "res://scenes/ExteriorHome.tscn"
const GARDEN := "res://scenes/CommunityGarden.tscn"
const SPOT_JOURNAL := Vector2(1130, 336)
const SPOT_PHOTO := Vector2(1180, 338)
const SPOT_FLOWER := Vector2(1280, 336)
const SPOT_SHED := Vector2(1230, 334)

var point_signals: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else "a"
	prefix = phase
	await boot()
	call(phase)


# ---------------------------------------------------------------- shared helpers

func user_file() -> String:
	return ProjectSettings.globalize_path("user://evervale_test_save.json")


func snap(name: String) -> void:
	save.save_game()
	DirAccess.copy_absolute(user_file(), OUT + "snap_" + name + ".json")


func restore(name: String) -> void:
	DirAccess.copy_absolute(OUT + "snap_" + name + ".json", user_file())
	save.load_game()
	save.state.pending_spawn = ""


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


func map_click_place(id: String, timeout: float = 60.0) -> bool:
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


func sleep_at_bed() -> void:
	var s = cur()
	await click_walk(Vector2(720, 720))
	await wait(0.4)
	if not s.scripted:
		await tap(KEY_E)
	var seen: Array = []
	var t := 0.0
	while t < 40.0:
		await wait(0.5)
		t += 0.5
		if dialogue_open():
			var tx := dialogue_text()
			if not seen.has(tx):
				seen.append(tx)
				say("  night/morning line: " + tx)
			await tap(KEY_E)
		elif not s.scripted and seen.size() > 0:
			break
	await wait(1.0)


func texts_of(node: Node, out: Array) -> void:
	if node is Label and node.is_visible_in_tree() and node.text != "":
		out.append(node.text)
	elif node is Button and node.is_visible_in_tree() and node.text != "":
		out.append("[btn] " + node.text)
	for c in node.get_children():
		texts_of(c, out)


func visible_texts(node: Node) -> Array:
	var out: Array = []
	texts_of(node, out)
	return out


func mara_scan(label: String) -> void:
	var all := " ".join(PackedStringArray(log_lines)).to_lower()
	say("MARA SCAN (%s) in all logged text so far: %s" % [label, str(all.find("mara") != -1)])


func dlg_all(every: float = 0.9) -> int:
	return await read_dialogue(40.0, false, every)


# ---------------------------------------------------------------- setup phases

## a: water the plot, sleep, Henry, the three flowers.
func a() -> void:
	settled()
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(HOME)
	await click_walk(Vector2(530, 590))
	if not dialogue_open():
		await tap(KEY_E)
	await wait(0.3)
	await read_dialogue(30.0, false, 0.7)
	await wait(1.5)
	say("watered=%s OBJ %s" % [str(world().get("garden_plot_watered")), objective()])
	await to_bedroom_from_garden()
	await sleep_at_bed()
	say("after night OBJ " + objective())
	await click_walk(Vector2(280, 985))
	await wait(1.2)
	await wait_scene("res://scenes/HomeFloor1.tscn")
	await click_walk(Vector2(725, 980))
	await wait(1.2)
	await wait_scene(HOME)
	await to_map_from_garden()
	await map_click_place("town_square")
	await wait_scene("res://scenes/TownSquare.tscn")
	await click_walk(Vector2(760, 500))
	await wait(0.5)
	await read_dialogue(60.0, false, 0.9)
	say("henry_shed_told=%s OBJ %s" % [str(world().get("henry_shed_told")), objective()])
	await wait(2.5)
	await click_walk(Vector2(750, 725))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await map_click_place("forest")
	await wait_scene("res://scenes/Forest.tscn")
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
		if not dialogue_open():
			await tap(KEY_E)
		await wait(0.5)
		await read_dialogue(30.0, false, 0.7)
	say("flowers_done=%s OBJ %s" % [str(world().get("garden_flowers_done")), objective()])
	snap("flowers_done")
	finish()


## b: the Community Garden: the mud event, three clues, open the shed, take the can.
func b() -> void:
	restore("flowers_done")
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	await map_click_place("greenhouse")
	await wait_scene(GARDEN)
	var g = cur()
	await click_world(Vector2(1230, 250))
	for i in 80:
		await wait(0.25)
		if dialogue_open() and i % 6 == 5:
			await tap(KEY_E)
	await read_dialogue(30.0, false, 0.8)
	await shot("mud_started")
	for thing in [["tree", Vector2(1440, 335)], ["footprints", Vector2(1150, 420)], ["fabric", Vector2(1060, 305)]]:
		await click_walk(thing[1])
		await wait(0.5)
		if not dialogue_open():
			await tap(KEY_E)
			await wait(0.5)
		await shot("inspect_" + thing[0])
		await read_dialogue(30.0, false, 0.8)
	await wait(2.0)
	await shot("mud_all_done")
	await click_walk(Vector2(1230, 385))
	await wait(0.6)
	if not dialogue_open():
		await tap(KEY_E)
	await wait(0.5)
	await read_dialogue(30.0, false, 0.8)
	say("shed_opened=%s can=%s OBJ %s" % [str(world().get("shed_opened")), str(save.state.inventory.get("watering_can")), objective()])
	snap("can_done")
	finish()


## c: decorate with Amelia: EV-MQ-002 ends, EV-MQ-003 starts.
func c() -> void:
	restore("can_done")
	await enter_scene_as_saved(GARDEN, "from_map")
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	await map_click_place("home")
	await wait_scene(HOME)
	for sid in [["1", Vector2(440, 470)], ["2", Vector2(400, 570)], ["3", Vector2(450, 670)]]:
		await click_walk(sid[1])
		await wait(0.6)
		await read_dialogue(60.0, false, 0.9)
		await wait(1.0)
	for i in 8:
		await wait(1.0)
		if dialogue_open():
			await read_dialogue(40.0, false, 0.9)
	await shot("finale_end")
	say("decorated=%s completed=%s active=%s OBJ %s can=%s" % [str(world().get("garden_decorated")), str(save.state.completed_missions), tracker.active_mission(), objective(), str(save.state.inventory.get("watering_can"))])
	await click_walk(Vector2(600, 760))
	await shot("finale_walk_coco")
	snap("finale")
	finish()


# ---------------------------------------------------------------- shed helpers

func viewer_info() -> String:
	var v = hud().viewer
	return "viewer visible=%s photo_id=[%s] texts=%s" % [str(v.visible), str(hud()._photo_id), str(visible_texts(v))]


## Walks to a spot, logs the prompt, presses E, and returns the dialogue pages read.
func go_use(pos: Vector2, what: String) -> void:
	var clicked_then_keys := pos != SPOT_SHED
	if clicked_then_keys:
		# A click on a spot is swallowed by the footprints' glint rect (see report): walk by click to open ground, then by keys.
		await click_walk(Vector2(1230, 390))
		await key_walk(pos, 8.0, 10.0)
	else:
		await click_walk(pos)
	await wait(0.4)
	var nb = cur().get("nearby")
	say("AT %s: nearby=%s %s" % [what, str(nb.get("id", "") if nb is Dictionary else nb), state_line()])
	if not dialogue_open() and not hud().viewer.visible:
		await tap(KEY_E)
	await wait(0.8)


## Generic viewer: screenshot, wait for MIN_SECONDS, close with E (or Esc).
func close_viewer_generic(label: String, use_esc: bool = false) -> void:
	var n := 0
	while hud().viewer.visible and n < 6:
		n += 1
		await wait(1.0)
		await shot("%s_view%d" % [label, n])
		say("  " + viewer_info())
		await tap(KEY_ESCAPE if use_esc else KEY_E)
		await wait(0.5)


func viewer_point_button(id: String) -> Control:
	return hud().viewer._point_buttons.get(id)


func photo_session(close_with: String = "esc") -> void:
	var v = hud().viewer
	point_signals.clear()
	if not v.point_examined.is_connected(_on_point):
		v.point_examined.connect(_on_point)
	await wait(1.0)
	say("PHOTO opened: photo_id=%s status=%s pre-examined=%s has_back=%s showing_back=%s" % [str(hud()._photo_id), save.evidence_status("EV-PH-01"), str(save.evidence_points("EV-PH-01")), str(v.has_back()), str(v.showing_back)])
	say("  texts: " + str(visible_texts(v)))
	await shot("photo_front")
	# flip to the back by R
	await tap(KEY_R)
	await wait(0.6)
	say("after R: showing_back=%s points_visible=%s texts=%s" % [str(v.showing_back), str(v._points_layer.visible), str(visible_texts(v))])
	await shot("photo_back")
	await tap(KEY_R)
	await wait(0.6)
	say("after R again: showing_back=%s points_visible=%s" % [str(v.showing_back), str(v._points_layer.visible)])
	# flip by clicking the photo (tap turns it over)
	var holder_c: Vector2 = v._photo_holder.get_global_rect().get_center()
	# click an empty place on the photo (away from zoom points): top-left quarter
	var hr: Rect2 = v._photo_holder.get_global_rect()
	await click(hr.position + hr.size * Vector2(0.15, 0.12))
	await wait(0.6)
	say("after click on photo: showing_back=%s" % str(v.showing_back))
	if v.showing_back:
		await click(hr.position + hr.size * Vector2(0.15, 0.12))
		await wait(0.6)
		say("after 2nd click: showing_back=%s" % str(v.showing_back))
	# zoom points by CLICK
	for id in ["flower", "can", "girl"]:
		var b := viewer_point_button(id)
		if b == null:
			say("NO point button " + id)
			continue
		var r: Rect2 = b.get_global_rect()
		var before: int = point_signals.size()
		await click(r.get_center())
		await wait(0.4)
		say("CLICK point %s rect=%s -> signals=%d selected=%s text=[%s] saved=%s" % [id, str(r), point_signals.size() - before, str(v._selected_point), v._point_text.text, str(save.evidence_points("EV-PH-01"))])
		await shot("photo_point_click_" + id)
	# KEYBOARD: 1 2 3
	for k in [[KEY_1, "flower"], [KEY_2, "can"], [KEY_3, "girl"]]:
		var before2: int = point_signals.size()
		v._selected_point = ""
		v._point_text.text = ""
		await tap(k[0])
		await wait(0.3)
		say("KEY %s -> signals=%d selected=%s text=[%s]" % [OS.get_keycode_string(k[0]), point_signals.size() - before2, str(v._selected_point), v._point_text.text])
		if v._selected_point != k[1]:
			say("  MISMATCH expected " + k[1])
	await shot("photo_point_keyboard_done")
	# Tab focus keyboard path (Enter on a focused point)
	var fb := viewer_point_button("can")
	fb.grab_focus()
	v._selected_point = ""
	await tap(KEY_ENTER)
	await wait(0.3)
	say("FOCUS+Enter on 'can' button: selected=%s" % str(v._selected_point))
	say("before close: status=%s points=%s" % [save.evidence_status("EV-PH-01"), str(save.evidence_points("EV-PH-01"))])
	await wait(0.5)
	if close_with == "esc":
		await tap(KEY_ESCAPE)
	else:
		await tap(KEY_E)
	await wait(0.6)
	say("after close (%s): viewer visible=%s status=%s points=%s" % [close_with, str(v.visible), save.evidence_status("EV-PH-01"), str(save.evidence_points("EV-PH-01"))])


func _on_point(id: String) -> void:
	point_signals.append(id)


## The journal: open with J, log its texts, screenshot, close with J.
func journal_check(label: String) -> void:
	var j = hud().journal
	await tap(KEY_J)
	await wait(0.7)
	say("JOURNAL %s visible=%s" % [label, str(j.visible)])
	var tx := visible_texts(j)
	say("  journal texts: " + str(tx))
	await shot("journal_" + label)
	var joined := " | ".join(PackedStringArray(tx))
	say("  has Photographs=%s has 'Hale' or EV-CL-004 title=%s" % [str(joined.find("Photographs") != -1), str(joined.to_lower().find("journal") != -1 or joined.find("Hale") != -1)])
	say("  collected_clues=%s evidence=%s" % [str(save.state.collected_clues), str(save.state.evidence)])
	await tap(KEY_J)
	await wait(0.5)
	say("  J again -> visible=%s" % str(j.visible))


func status_line() -> String:
	var w := world()
	return "can_in_inv=%s can_ret=%s jr=%s ph=%s fl=%s recipe=%s seed=%s completed=%s active=%s OBJ=%s" % [str(save.state.inventory.get("watering_can")), str(w.get("shed_can_returned")), str(w.get("shed_journal_read")), str(w.get("shed_photo_seen")), str(w.get("shed_flower_seen")), str(w.get("recipe_garden_tonic")), str(save.state.inventory.get("seed_packet_old")), str(save.state.completed_missions), tracker.active_mission(), objective()]


# ---------------------------------------------------------------- test phases

## t1: the main run, with a leave-and-return in the middle.
func t1() -> void:
	restore("finale")
	say("START " + status_line())
	await enter_scene_as_saved("res://scenes/WorldMap.tscn", "")
	say("map marked " + str(cur().marked))
	await shot("map_marked")
	await map_click_place("greenhouse")
	await wait_scene(GARDEN)
	var g = cur()
	await shot("garden_arrive")
	say("interactables: " + str(g.interactables.map(func(i): return str(i.get("id")) + ":" + str(i.get("label")))))
	await journal_check("before")
	# 1. the can
	await go_use(SPOT_SHED, "shed (can)")
	await shot("can_prompt")
	await read_dialogue(30.0, false, 0.9)
	await wait(0.8)
	say("after can: " + status_line())
	await shot("after_can")
	# 2. the journal (two pages)
	await go_use(SPOT_JOURNAL, "journal")
	await close_viewer_generic("old_journal")
	await read_dialogue(30.0, false, 0.9)
	say("after journal: " + status_line())
	await shot("after_journal")
	# leave mid-way and re-enter
	await click_walk(Vector2(798, 925))
	await wait(1.5)
	await wait_scene("res://scenes/WorldMap.tscn")
	say("map mid-way marked " + str(cur().marked) + " OBJ " + objective())
	await map_click_place("greenhouse")
	await wait_scene(GARDEN)
	g = cur()
	say("re-entered: " + status_line())
	say("interactables: " + str(g.interactables.map(func(i): return str(i.get("id")) + ":" + str(i.get("label")))))
	await shot("garden_reentered")
	# 3. the photograph
	await go_use(SPOT_PHOTO, "photograph")
	await photo_session("esc")
	await read_dialogue(30.0, false, 0.9)
	say("after photo: " + status_line())
	await shot("after_photo")
	# 4. the pressed flower
	await go_use(SPOT_FLOWER, "pressed flower")
	await shot("flower_prompt")
	await read_dialogue(40.0, false, 0.9)
	await wait(1.5)
	say("after flower: " + status_line())
	await shot("after_flower")
	for i in 6:
		if dialogue_open():
			await read_dialogue(30.0, false, 0.9)
		await wait(0.7)
	say("FINAL: " + status_line() + " notes=" + str(notes))
	say("evidence=%s clues=%s" % [str(save.state.evidence), str(save.state.collected_clues)])
	await journal_check("after")
	# inventory screen
	await tap(KEY_I)
	await wait(0.6)
	await shot("inventory_after")
	say("inventory texts: " + str(visible_texts(hud().inventory)))
	await tap(KEY_ESCAPE)
	await wait(0.4)
	mara_scan("t1")
	snap("done")
	finish()


## t2: revisit after completion: all four spots again; nothing is granted twice.
func t2() -> void:
	restore("done")
	say("START " + status_line())
	await enter_scene_as_saved(GARDEN, "from_map")
	var g = cur()
	say("interactables: " + str(g.interactables.map(func(i): return str(i.get("id")) + ":" + str(i.get("label")))))
	notes.clear()
	await go_use(SPOT_SHED, "shed after completion")
	await read_dialogue(30.0, false, 0.9)
	await go_use(SPOT_JOURNAL, "journal again")
	await close_viewer_generic("again_journal")
	await read_dialogue(30.0, false, 0.9)
	await go_use(SPOT_PHOTO, "photo again")
	if hud().viewer.visible:
		await photo_session("e")
	await read_dialogue(30.0, false, 0.9)
	await go_use(SPOT_FLOWER, "flower again")
	await read_dialogue(30.0, false, 0.9)
	await wait(1.0)
	say("FINAL: " + status_line() + " notes=" + str(notes))
	say("completed EV-MQ-003 count=%d seed=%s" % [save.state.completed_missions.count("EV-MQ-003"), str(save.state.inventory.get("seed_packet_old"))])
	await shot("revisit_end")
	mara_scan("t2")
	finish()


## t3: the can is not in the inventory (removed through the save API, as the game has no drop action).
func t3() -> void:
	restore("finale")
	save.remove_item("watering_can")
	say("START (can removed) " + status_line())
	await enter_scene_as_saved(GARDEN, "from_map")
	var g = cur()
	say("interactables: " + str(g.interactables.map(func(i): return str(i.get("id")) + ":" + str(i.get("label")))))
	await go_use(SPOT_SHED, "shed without can")
	await shot("nocan_prompt")
	await read_dialogue(30.0, false, 0.9)
	say("after: " + status_line())
	# the other three still work?
	await go_use(SPOT_JOURNAL, "journal")
	await close_viewer_generic("nocan_journal")
	await read_dialogue(30.0, false, 0.9)
	await go_use(SPOT_PHOTO, "photo")
	if hud().viewer.visible:
		await photo_session("esc")
	await read_dialogue(30.0, false, 0.9)
	await go_use(SPOT_FLOWER, "flower")
	await read_dialogue(30.0, false, 0.9)
	await wait(1.0)
	say("FINAL (can missing): " + status_line())
	await go_use(SPOT_SHED, "shed after the rest")
	await read_dialogue(30.0, false, 0.9)
	await journal_check("nocan_end")
	finish()


## t4: walk by keys only to each spot and press E (keyboard route), plus a close with E on journal pages.
func t4() -> void:
	restore("finale")
	await enter_scene_as_saved(GARDEN, "from_map")
	var g = cur()
	await key_walk(Vector2(1230, 400), 14.0, 12.0)
	await key_walk(SPOT_SHED + Vector2(0, 10), 14.0, 8.0)
	say("keys at shed: " + state_line())
	await tap(KEY_E)
	await wait(0.8)
	await read_dialogue(30.0, false, 0.9)
	say("after: " + status_line())
	await key_walk(SPOT_PHOTO + Vector2(0, 10), 14.0, 8.0)
	say("keys at photo: " + state_line())
	await tap(KEY_E)
	await wait(1.0)
	if hud().viewer.visible:
		await photo_session("e")
	await read_dialogue(30.0, false, 0.9)
	say("after: " + status_line())
	await shot("keys_end")
	finish()


## t5: probes after completion: direct click on a spot, journal cards, zoom-point drawing/focus.
func t5() -> void:
	restore("done")
	await enter_scene_as_saved(GARDEN, "from_map")
	var g = cur()
	say("objective panel visible=%s title=[%s]" % [str(hud().objective_panel.visible), objective()])
	await click_walk(Vector2(1230, 390))
	# probe: click directly ON the journal spot and the photo spot (what a player would do)
	for spot in [[SPOT_JOURNAL, "journal"], [SPOT_PHOTO, "photo"]]:
		await click_walk(Vector2(1230, 390))
		var before: Vector2 = g.player.position
		await click_world(spot[0])
		await wait(3.0)
		var nb = g.get("nearby")
		say("DIRECT CLICK on %s spot %s: player %s -> %s nearby=%s dlg=%s" % [spot[1], str(spot[0]), str(before), str(g.player.position), str(nb.get("id", "")) if nb is Dictionary else "", str(dialogue_open())])
		await read_dialogue(20.0, false, 0.8)
		await close_viewer_generic("probe", true)
	# journal cards
	var j = hud().journal
	await tap(KEY_J)
	await wait(0.6)
	for y in [355, 450, 287]:
		await click(Vector2(250, y))
		await wait(0.5)
		say("JOURNAL card y=%d texts=%s" % [y, str(visible_texts(j))])
		await shot("journal_card_%d" % y)
	await tap(KEY_J)
	await wait(0.4)
	# open the photo through the journal's Photographs card
	await tap(KEY_J)
	await wait(0.5)
	await click(Vector2(250, 450))
	await wait(0.4)
	await click(Vector2(250, 450))
	await wait(1.2)
	say("clicked photo card twice: viewer visible=%s photo_id=%s" % [str(hud().viewer.visible), str(hud()._photo_id)])
	var v = hud().viewer
	if v.visible:
		for id in v._point_buttons:
			var b: Button = v._point_buttons[id]
			say("POINT %s focus=%s mouse_filter=%s draw_mode=%s size=%s vis=%s flat=%s focus_mode=%s layer_vis=%s layer_mod=%s" % [id, str(b.has_focus()), str(b.mouse_filter), str(b.get_draw_mode()), str(b.size), str(b.is_visible_in_tree()), str(b.flat), str(b.focus_mode), str(v._points_layer.visible), str(v._points_layer.modulate)])
		for n in 4:
			await tap(KEY_TAB)
			var fo = root.gui_get_focus_owner()
			say("TAB %d -> focus owner=%s" % [n, str(fo.name) if fo != null else "none"])
			await shot("tab_%d" % n)
		var fo2 = root.gui_get_focus_owner()
		v._selected_point = ""
		await tap(KEY_ENTER)
		await wait(0.3)
		say("ENTER on focus owner %s -> selected=%s" % [str(fo2.name) if fo2 != null else "none", str(v._selected_point)])
		v._selected_point = ""
		await tap(KEY_SPACE)
		await wait(0.3)
		say("SPACE -> selected=%s viewer_visible=%s" % [str(v._selected_point), str(v.visible)])
		await tap(KEY_ESCAPE)
		await wait(0.6)
	say("end: viewer=%s journal=%s" % [str(hud().viewer.visible), str(j.visible)])
	if j.visible:
		await tap(KEY_ESCAPE)
	mara_scan("t5")
	finish()


## t6: Tab to a zoom point, then Enter and Space.
func t6() -> void:
	restore("done")
	await enter_scene_as_saved(GARDEN, "from_map")
	await tap(KEY_J)
	await wait(0.5)
	await click(Vector2(250, 450))
	await wait(0.4)
	await click(Vector2(250, 450))
	await wait(1.2)
	var v = hud().viewer
	say("viewer visible=%s" % str(v.visible))
	await tap(KEY_TAB)
	var fo = root.gui_get_focus_owner()
	say("TAB1 focus=%s" % (str(fo.name) if fo != null else "none"))
	v._selected_point = ""
	await tap(KEY_ENTER)
	await wait(0.3)
	say("ENTER -> selected=[%s]" % v._selected_point)
	await tap(KEY_TAB)
	v._selected_point = ""
	await tap(KEY_SPACE)
	await wait(0.3)
	say("TAB2 focus=%s SPACE -> selected=[%s] viewer_visible=%s" % [str(root.gui_get_focus_owner().name), v._selected_point, str(v.visible)])
	await tap(KEY_ESCAPE)
	finish()
