extends SceneTree
## INTERACTIVE tour of the P3 trail art (EV-MQ-005). Not an automated test: the owner controls the window.
## Run (windowed):  Godot_v4.7.2-stable_win64.exe --path . -s res://tests/tour_trail_art.gd
## Uses the TEST save (user://evervale_test_save.json, picked by SaveSystem because this script lives in res://tests/).
## F2 = next stop, F1 = previous stop. WASD / E / I / J / Esc work as in the game.
## Hidden QA switch:  -- shots=<absolute dir>   visits every stop, saves a PNG of each, prints facts, then quits.

const W03 := "res://scenes/woodland/W03.tscn"
const W04 := "res://scenes/woodland/W04.tscn"
const W05 := "res://scenes/woodland/W05.tscn"
## Mark spots come from data/woodland/W03..W05.json (pos); the player stands ~40px from it on walkable ground, facing it.
const STOPS := [
	{"name": "Carved LEAF mark (W03)", "scene": W03, "spawn": "from_W01", "target": Vector2(1566, 520), "stand": Vector2(1528, 520), "state": "marks"},
	{"name": "Carved FENCE mark (W04)", "scene": W04, "spawn": "from_W03", "target": Vector2(516, 322), "stand": Vector2(559, 347), "state": "marks"},
	{"name": "Carved LENS mark (W05)", "scene": W05, "spawn": "from_W04", "target": Vector2(978, 58), "stand": Vector2(958, 92), "state": "marks"},
	{"name": "Trail cache CLOSED (W05)", "scene": W05, "spawn": "from_W04", "target": Vector2(1196, 246), "stand": Vector2(1180, 285), "state": "all_marks"},
	{"name": "Trail cache OPEN and empty (W05)", "scene": W05, "spawn": "from_W04", "target": Vector2(1196, 246), "stand": Vector2(1180, 285), "state": "opened"},
	{"name": "Trail Cache Key icon (inventory)", "scene": W05, "spawn": "from_W04", "target": Vector2(1196, 246), "stand": Vector2(1180, 285), "state": "opened", "screen": "inventory"},
	{"name": "Partial cabin map (item viewer)", "scene": W05, "spawn": "from_W04", "target": Vector2(1196, 246), "stand": Vector2(1180, 285), "state": "opened", "screen": "map"},
]


## Catches F1/F2 even while the tree is paused or a screen is open.
class KeyCatcher extends Node:
	var on_key: Callable

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _input(event: InputEvent) -> void:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F1, KEY_F2]:
			get_viewport().set_input_as_handled()
			on_key.call(1 if event.keycode == KEY_F2 else -1)


var save
var tracker
var caption: Label
var index := 0
var busy := false
var shots_dir := ""


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			shots_dir = arg.substr(6)
	var usable := DisplayServer.screen_get_usable_rect()
	root.size = Vector2i(mini(1600, usable.size.x), mini(900, usable.size.y))
	root.position = usable.position + (usable.size - root.size) / 2
	var layer := CanvasLayer.new()
	layer.layer = 200
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(layer)
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 15)
	caption.add_theme_color_override("font_color", Color(1, 0.96, 0.8))
	caption.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	caption.add_theme_constant_override("outline_size", 6)
	# Bottom left, above the quick slots: clear of the objective panel, the buttons and the E prompt.
	caption.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	caption.grow_vertical = Control.GROW_DIRECTION_BEGIN
	caption.offset_left = 14
	caption.offset_bottom = -92
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(caption)
	var keys := KeyCatcher.new()
	keys.on_key = _step
	root.add_child(keys)
	if shots_dir != "":
		await _qa_run()
		return
	await _goto(0)


func _step(delta: int) -> void:
	if busy:
		return
	await _goto(clampi(index + delta, 0, STOPS.size() - 1))


## Settled start state for EV-MQ-005 (EV-MQ-001..004 done, clues 001-003, EV-MQ-005 active), plus the stop's own flags.
func _seed(kind: String) -> void:
	save.state = save.new_game_state()
	var w: Dictionary = save.state.world_state
	w["opening_stage"] = "done"
	w["house_task"] = "done"
	w["talked_to"] = ["coco", "charlie", "henry_collins"]
	w["visited_scenes"] = ["cafe"]
	w["cafe_welcome_done"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	for k in ["garden_quest_given", "henry_shed_told", "garden_decorated", "shed_can_returned", "shed_journal_read", "shed_photo_seen", "shed_flower_seen"]:
		w[k] = true
	for mid in tracker.main_mission_ids():
		if mid == "EV-MQ-005":
			break
		if not save.state.completed_missions.has(mid):
			save.state.completed_missions.append(mid)
	for clue in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
		if not save.state.collected_clues.has(clue):
			save.state.collected_clues.append(clue)
	if kind in ["all_marks", "opened"]:
		for f in ["trail_symbol_leaf_seen", "trail_symbol_fence_seen", "trail_symbol_lens_seen"]:
			w[f] = true
	if kind == "opened":
		# The state after taking the contents (flags first, as trail_signs.gd does); the rewards are given exactly once, here.
		w["puzzle_pz001_solved"] = true
		w["trail_cache_opened"] = true
		w["trail_signs_rewarded"] = true
		w["north_trail_open"] = true
		w["cabin_route_known"] = true
		w["puzzles"] = {"EV-PZ-001": {"solved": true, "attempts": 0, "hints": 0, "state": ["leaf", "fence", "lens"]}}
		save.add_item("trail_cache_key")
		save.add_item("cabin_map_partial")
	save.state.pending_spawn = ""
	tracker.update()
	save.save_game()


## Closes every open screen, dialogue and pause so a stop starts clean.
func _clean() -> void:
	var hud = root.get_node_or_null("/root/Hud")
	paused = false
	if hud != null:
		if hud.pause_menu.is_open:
			hud.pause_menu.close()
		if hud.viewer.visible:
			hud.viewer.close()
		if hud.inventory.visible:
			hud.inventory.hide_inventory()
		if hud.journal.visible:
			hud.journal.hide_journal()
		if hud.floor_map.visible:
			hud.floor_map.close()
		if hud.puzzle_screen.visible:
			hud.puzzle_screen.hide_puzzle()
	var s = current_scene
	if s != null and "scene_dialogue" in s and s.scene_dialogue != null:
		var guard := 0
		while s.scene_dialogue.is_open and guard < 60:
			s.scene_dialogue.advance()
			guard += 1
	paused = false
	root.get_node("/root/HudEvents").screen_open = false


func _goto(i: int) -> void:
	busy = true
	index = i
	var stop: Dictionary = STOPS[i]
	_clean()
	_seed(stop.state)
	save.state.pending_spawn = stop.spawn
	change_scene_to_file(stop.scene)
	var t := 0.0
	while t < 12.0:
		await process_frame
		t += 0.016
		var s = current_scene
		if s != null and s.scene_file_path == stop.scene and s.is_node_ready() and s.get("player") != null:
			break
	await create_timer(0.6).timeout
	var scene = current_scene
	scene.player.position = stop.stand
	scene.sprite.face(stop.target - stop.stand)
	save.state.pending_spawn = ""
	caption.text = "Stop %d/%d - %s - F1/F2 to change stop" % [i + 1, STOPS.size(), stop.name]
	await create_timer(0.4).timeout
	var hud_events = root.get_node("/root/HudEvents")
	match String(stop.get("screen", "")):
		"inventory":
			hud_events.screen_requested.emit("inventory")
			await process_frame
			var inv = root.get_node("/root/Hud").inventory
			var at: int = inv._items.find("trail_cache_key")
			if at >= 0:
				inv._select(at)
		"map":
			hud_events.item_view_requested.emit("cabin_map_partial")
	busy = false


# ---------------------------------------------------------------- QA mode (screenshots), not for the owner

func _qa_run() -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	for i in STOPS.size():
		await _goto(i)
		await create_timer(1.2).timeout
		var s = current_scene
		var hud = root.get_node("/root/Hud")
		print("QA stop %d %s | scene=%s player=%s walkable=%s prompt=[%s] screen_open=%s paused=%s inv_selected=%s viewer=%s caption=[%s]" % [i + 1, STOPS[i].name, s.scene_file_path.get_file(), str(s.player.position), str(s.is_walkable(s.player.position)),str(hud.prompt.prompt_text), str(root.get_node("/root/HudEvents").screen_open), str(paused), str(hud.inventory._selected), str(hud.viewer.visible), caption.text])
		var img := root.get_texture().get_image()
		img.save_png("%s/stop_%d.png" % [shots_dir, i + 1])
	quit(0)
