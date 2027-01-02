extends SceneTree
## Playtest helpers (QA only): drive the real game with simulated input events. Scenario scripts extend this file.
## Not a test that runs headless: it needs a window. Never sets quest flags; reads state only to decide what to press.

const OUT := "C:/Users/IT/AppData/Local/Temp/claude/56d9a913d149c5e6/5c0d8a19-04a3-4824-ab6a-f585f99e70ec/scratchpad/pt/"
const PACE := 0.3

var save
var tracker
var log_lines: Array[String] = []
var notes: Array[String] = []
var shots := 0
var prefix := "s"
var mouse_pos := Vector2(480, 270)


func say(text: String) -> void:
	var line := "[%6.1f] %s" % [Time.get_ticks_msec() / 1000.0, text]
	print(line)
	log_lines.append(line)


func boot() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	tracker = load("res://scripts/mission_tracker.gd")
	root.get_node("/root/HudEvents").notification_requested.connect(func(text: String):
		notes.append(text)
		say("NOTIFY: " + text))
	DirAccess.make_dir_recursive_absolute(OUT)


func settled() -> void:
	save.state = save.new_game_state()
	var world: Dictionary = save.state.world_state
	world["opening_stage"] = "done"
	world["house_task"] = "done"
	world["boxes_moved"] = true
	world["garden_asked"] = true
	world["first_night_done"] = true
	world["talked_to"] = ["coco", "charlie", "henry_collins"]
	world["visited_scenes"] = ["cafe"]
	world["cafe_welcome_done"] = true
	save.state.cutscenes_viewed = ["CS-003"]
	tracker.update()


## Settled start state for EV-MQ-004: everything before it is done, including the shed (EV-MQ-003). Start state only.
func settled_post_shed() -> void:
	settled()
	var w: Dictionary = save.state.world_state
	for k in ["garden_quest_given", "henry_shed_told", "garden_decorated", "shed_can_returned", "shed_journal_read", "shed_photo_seen", "shed_flower_seen"]:
		w[k] = true
	tracker.update()
	notes.clear()


## Settled start state for EV-MQ-005: everything before it is done (EV-MQ-001..004) and clues EV-CL-001..003 are collected. Start state only.
func settled_post_name() -> void:
	settled_post_shed()
	for mid in tracker.main_mission_ids():
		if mid == "EV-MQ-005":
			break
		if not save.state.completed_missions.has(mid):
			save.state.completed_missions.append(mid)
	for clue in ["EV-CL-001", "EV-CL-002", "EV-CL-003"]:
		if not save.state.collected_clues.has(clue):
			save.state.collected_clues.append(clue)
	tracker.update()
	notes.clear()


func world() -> Dictionary:
	return save.state.world_state


func cur():
	return current_scene


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func pace() -> void:
	await wait(PACE)


# ---------------------------------------------------------------- input

func key_down(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)


func key_up(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = false
	Input.parse_input_event(e)


func tap(code: Key, hold: float = 0.08) -> void:
	key_down(code)
	await wait(hold)
	key_up(code)
	await pace()


func hold_keys(codes: Array, seconds: float) -> void:
	for c in codes:
		key_down(c)
	await wait(seconds)
	for c in codes:
		key_up(c)


func mouse_move(p: Vector2) -> void:
	mouse_pos = p
	root.warp_mouse(p)
	await wait(0.05)
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func click(p: Vector2) -> void:
	await mouse_move(p)
	await wait(0.05)
	var d := InputEventMouseButton.new()
	d.position = p
	d.global_position = p
	d.button_index = MOUSE_BUTTON_LEFT
	d.pressed = true
	d.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(d)
	await wait(0.06)
	var u := InputEventMouseButton.new()
	u.position = p
	u.global_position = p
	u.button_index = MOUSE_BUTTON_LEFT
	u.pressed = false
	Input.parse_input_event(u)
	await pace()


func w2s(world_pos: Vector2) -> Vector2:
	return root.get_canvas_transform() * world_pos


func click_world(world_pos: Vector2) -> void:
	await click(w2s(world_pos))


# ---------------------------------------------------------------- looking

func shot(label: String) -> void:
	shots += 1
	var img := root.get_texture().get_image()
	var path := "%s%s_%02d_%s.png" % [OUT, prefix, shots, label]
	img.save_png(path)
	say("SHOT " + path.get_file())


func scene_name() -> String:
	var s = cur()
	return str(s.scene_file_path) if s != null else "<none>"


func hud():
	return root.get_node_or_null("/root/Hud")


func objective() -> String:
	var h = hud()
	if h == null:
		return "?"
	var o = h.objective_panel
	return "%s | %s" % [o.objective_title, o.objective_description]


func prompt_text() -> String:
	var h = hud()
	return str(h.prompt.prompt_text) if h != null else "?"


func dialogue_open() -> bool:
	var s = cur()
	return s != null and "scene_dialogue" in s and s.scene_dialogue != null and s.scene_dialogue.is_open


func dialogue_text() -> String:
	var s = cur()
	if s == null or not ("scene_dialogue" in s) or s.scene_dialogue == null:
		return ""
	var d = s.scene_dialogue
	return "%s: %s" % [d._speaker_label.text, d._text_label.text]


func state_line() -> String:
	var s = cur()
	var p = s.get("player") if s != null else null
	var pos = p.position if p != null else Vector2.ZERO
	return "scene=%s pos=(%d,%d) day=%s obj=[%s] prompt=[%s] dlg=%s" % [scene_name().get_file(), pos.x, pos.y, save.state.day, objective(), prompt_text(), dialogue_open()]


# ---------------------------------------------------------------- scenes

func go_scene(path: String) -> void:
	change_scene_to_file(path)
	await wait_scene(path)


func wait_scene(path: String, timeout: float = 12.0) -> bool:
	var t := 0.0
	while t < timeout:
		await process_frame
		t += 0.016
		var s = cur()
		if s != null and s.scene_file_path == path and s.is_node_ready() and (s.get("player") != null or path.ends_with("StartScreen.tscn")):
			await wait(0.6)
			say("ARRIVED " + path.get_file() + "  " + state_line())
			return true
	say("TIMEOUT waiting for " + path + " (now " + scene_name() + ")")
	return false


## Reads dialogue lines like a player: logs each page, presses E (or clicks) to advance.
func read_dialogue(max_seconds: float = 40.0, use_click: bool = false, every: float = 1.0) -> int:
	var pages := 0
	var t := 0.0
	var last := ""
	while dialogue_open() and t < max_seconds:
		var txt := dialogue_text()
		if txt != last:
			pages += 1
			last = txt
			say("  DLG> " + txt)
			if pages == 1:
				await shot("dialogue_first")
		await wait(every)
		t += every
		if use_click:
			await click(Vector2(480, 400))
		else:
			await tap(KEY_E)
	await wait(0.4)
	return pages


## Clicks toward a world point and waits for the click-walker to finish (or timeout).
func click_walk(target: Vector2, timeout: float = 14.0) -> bool:
	await click_world(target)
	var s = cur()
	var t := 0.0
	while t < timeout:
		await wait(0.15)
		t += 0.15
		s = cur()
		if s == null or not is_instance_valid(s):
			return true
		if s.get("transitioning") == true:
			return true
		if s.get("click_walker") != null and not s.click_walker.is_walking():
			break
	return true


## Holds WASD toward a world point (keys only, no pathfinding). Stops when close or after the time.
func key_walk(target: Vector2, tol: float = 14.0, timeout: float = 8.0) -> void:
	var t := 0.0
	var s = cur()
	var held := {}
	while t < timeout and is_instance_valid(s):
		var p: Vector2 = s.player.position
		var d := target - p
		if d.length() < tol:
			break
		var want := {KEY_A: d.x < -tol * 0.5, KEY_D: d.x > tol * 0.5, KEY_W: d.y < -tol * 0.5, KEY_S: d.y > tol * 0.5}
		for k in want:
			if want[k] and not held.get(k, false):
				key_down(k)
				held[k] = true
			elif not want[k] and held.get(k, false):
				key_up(k)
				held[k] = false
		await wait(0.05)
		t += 0.05
	for k in held:
		if held[k]:
			key_up(k)
	await wait(0.1)


func finish(code: int = 0) -> void:
	var f := FileAccess.open(OUT + prefix + "_log.txt", FileAccess.WRITE)
	for l in log_lines:
		f.store_line(l)
	f.close()
	quit(code)
