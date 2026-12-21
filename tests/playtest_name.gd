extends "res://tests/playtest_lib.gd"
## QA playtest driver: A Name from the Past (EV-MQ-004). Real simulated key/mouse input only; the start state is set once
## through the library (settled_post_shed). Usage: -s res://tests/playtest_name.gd -- <phase>   (a b c d). Needs a window.
##  a: route A (favours: note + lamp), cabin lead from the elder.   b: journal route, cabin lead by Oliver (board first).
##  c: click_target conflict matrix + keyboard reach.   d: mid-conversation leave/reload, repeat talks.

const TOWN := "res://scenes/TownSquare.tscn"
const CAFE := "res://scenes/Cafe.tscn"
const KEYS := ["elder_spoken", "hale_path_done", "favour_fav_message_done", "favour_fav_poster_done", "favour_fav_lamp_done", "favours_done", "rose_hale_told", "memory_henry_heard", "memory_rose_heard", "memory_townsman_heard", "memories_heard", "memory_lapse_seen", "board_read", "northern_trail_rumour", "elder_cabin_told", "cabin_lead_known", "name_from_past_rewarded"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var phase: String = args[0] if args.size() > 0 else "a"
	prefix = "n" + phase
	await boot()
	call(phase)


var trace_gate := false


func trust(id: String) -> int:
	return int(save.state.character_trust.get(id, 0))


func info(label: String) -> void:
	var w := world()
	var parts: Array[String] = []
	for k in KEYS:
		if w.has(k) and not (typeof(w[k]) == TYPE_BOOL and w[k] == false) and not (typeof(w[k]) == TYPE_INT and w[k] == 0):
			parts.append("%s=%s" % [k, str(w[k])])
	say("INFO <%s> flags{%s} done004=%s trust amelia=%d rose=%d henry=%d townsman=%d notes=%d OBJ[%s]" % [label, ", ".join(PackedStringArray(parts)), str(save.state.completed_missions.has("EV-MQ-004")), trust("amelia_bennett"), trust("rose_west"), trust("henry_collins"), trust("townsman_business"), notes.size(), objective()])


func item(id: String) -> Dictionary:
	for it in cur().interactables:
		if it.get("id", "") == id:
			return it
	return {}


func crop(label: String, region: Rect2) -> void:
	var img := root.get_texture().get_image()
	var r := Rect2i(Vector2i(region.position), Vector2i(region.size))
	var part := img.get_region(r)
	part = part.duplicate()
	part.resize(int(region.size.x * 2), int(region.size.y * 2), Image.INTERPOLATE_NEAREST)
	shots += 1
	var path := "%s%s_%02d_%s.png" % [OUT, prefix, shots, label]
	part.save_png(path)
	say("SHOT " + path.get_file())


func to_square() -> void:
	save.state.pending_spawn = "from_map"
	save.save_game()
	await go_scene(TOWN)


## Click on a person/thing by id (click-to-walk, arrives and interacts), retrying when something else was reached. Returns pages read.
func talk(id: String, tag: String = "", read: bool = true) -> int:
	var tries := 0
	var home_scene: String = scene_name()
	while tries < 4:
		if scene_name() != home_scene:
			say("LEFT SCENE: now %s (wanted %s) while walking to %s; player pos before leaving unknown; going back" % [scene_name().get_file(), home_scene.get_file(), id])
			save.state.pending_spawn = "from_map"
			await go_scene(home_scene)
			trace_gate = true
		if trace_gate and scene_name().ends_with("TownSquare.tscn"):
			trace_gate = false
			await click_walk(Vector2(700, 610))
		var it := item(id)
		if it.is_empty():
			say("TALK %s: NO ITEM in %s" % [id, scene_name()])
			return -1
		gate_check(it.pos, id)
		await click_walk(it.pos)
		await wait(0.4)
		if not dialogue_open():
			var s = cur()
			if s == null or s.get("player") == null or s.get("nearby") == null:
				tries += 1
				continue
			say("TALK %s try %d: no dialogue after click-walk; player=%s item.pos=%s nearby=%s prompt=[%s]" % [id, tries, str(s.player.position), str(item(id).get("pos")), str(s.nearby.get("id", "")), prompt_text()])
			tries += 1
			continue
		say("TALK %s %s: dialogue opened, speaker=[%s]" % [id, tag, cur().scene_dialogue._speaker_label.text])
		break
	if not dialogue_open():
		return 0
	var pages := 0
	if read:
		pages = await read_dialogue(60.0, false, 0.9)
	await wait(1.2)
	return pages


func door(point: Vector2, scene: String) -> void:
	var from_scene := scene_name()
	gate_check(point, "door")
	await click_walk(point)
	await wait(1.0)
	if scene_name() == from_scene:
		var s = cur()
		say("DOOR click-walk to %s ended at %s (still in %s); trying keys" % [str(point), str(s.player.position), from_scene.get_file()])
		await key_walk(point, 10.0, 8.0)
		say("DOOR after keys: player=%s scene=%s" % [str(s.player.position), scene_name().get_file()])
		await wait(1.0)
	await wait_scene(scene)


func rumour_board_text() -> void:
	var all: Array = []
	var s = cur()
	for c in s.scene_dialogue.get_children():
		pass


# ---------------------------------------------------------------- phase a: route A (favours)

func a() -> void:
	settled_post_shed()
	await to_square()
	await shot("a_square_start")
	info("start (mission on, nothing done)")
	say("RUNTIME GATE_RECT=%s EXITS=%s" % [str(cur().GATE_RECT), str(cur().EXITS)])
	var elder := item("elder_ashby")
	say("elder item: %s" % str(elder.get("pos")))
	var ep: Vector2 = elder.get("pos", Vector2(590, 700))
	await crop("elder_closeup", Rect2(w2s(ep) - Vector2(110, 220), Vector2(220, 280)))
	# gating before the elder: Townsman, lamp, Townswoman
	await talk("townsman_business", "before elder")
	info("after townsman before elder (expect nothing)")
	await talk("square_lamp", "before elder")
	await talk("townswoman_shorts", "before elder")
	info("after lamp/townswoman before elder")
	# the elder: first talk, then a reminder
	await talk("elder_ashby", "first")
	info("after elder first")
	await shot("a_after_elder")
	await talk("elder_ashby", "reminder")
	info("after elder reminder")
	await talk("elder_ashby", "reminder 2")
	# Henry in the cafe: memory + favour note
	await door(Vector2(651, 471), CAFE)
	await shot("a_cafe")
	var hs = item("henry_collins")
	say("cafe henry pos %s" % str(hs.get("pos")))
	await talk("henry_collins", "cafe memory")
	info("after henry memory (note given)")
	await shot("a_henry_done")
	await talk("henry_collins", "cafe reminder")
	info("after henry reminder")
	await door(Vector2(835, 850), TOWN)
	# Rose: the note only (the first Rose talk must be the note, not the journal)
	await talk("rose_west", "deliver note")
	info("after rose note (favour 1)")
	# Townsman: memory + lapse + lamp
	await talk("townsman_business", "memory+lapse")
	info("after townsman memory")
	await shot("a_after_townsman")
	await talk("townsman_business", "lamp reminder")
	info("after townsman reminder")
	await talk("square_lamp", "fix lamp")
	info("after lamp (favour 2: expect hale_path_done, memories_heard, objective -> board)")
	await shot("a_after_lamp")
	await talk("square_lamp", "lamp repeat")
	# board
	var b := item("noticeboard")
	say("board item before read: label=[%s] action=%s" % [str(b.get("label")), str(b.get("action"))])
	await talk("noticeboard", "rumour board")
	await shot("a_after_board_dialogue_end")
	info("after board read (expect cabin lead still unknown, objective -> cabin)")
	await talk("noticeboard", "rumour board again")
	info("after board again (no change)")
	# elder: cabin
	await talk("elder_ashby", "cabin lead")
	info("after elder cabin (expect completion, +10 amelia)")
	await shot("a_completed")
	await wait(2.0)
	await talk("elder_ashby", "after completion")
	info("after elder again")
	# the rest: Rose journal talk, memory talk, third favour
	await talk("rose_west", "rose 2 (journal)")
	info("after rose 2")
	await talk("rose_west", "rose 3 (memory + poster)")
	info("after rose 3")
	await talk("rose_west", "rose 4 (poster reminder)")
	await talk("townswoman_shorts", "poster")
	info("after poster (optional favour 3)")
	await talk("rose_west", "rose 5 (default?)")
	await talk("townswoman_shorts", "after poster")
	info("end of route A")
	snap_end()
	finish()


func snap_end() -> void:
	save.save_game()
	say("tracker active mission now: [%s], completed list tail: %s" % [tracker.active_mission(), str(save.state.completed_missions)])


# ---------------------------------------------------------------- phase b: journal route, Oliver puts the cabin together

func b() -> void:
	settled_post_shed()
	await to_square()
	info("start")
	# board first (before elder): rumour board display
	await talk("noticeboard", "board before everything")
	await shot("b_board_after")
	info("after board read first")
	await talk("elder_ashby", "first")
	info("after elder")
	# Rose first: journal conversation
	await talk("rose_west", "journal talk")
	info("after rose journal (expect hale_path_done, rose_hale_told, and Oliver cabin line since board_read)")
	await wait(1.5)
	info("after rose journal + wait")
	await shot("b_after_rose")
	await talk("rose_west", "rose memory")
	info("after rose memory")
	await talk("townswoman_shorts", "poster")
	info("after poster")
	await talk("townsman_business", "memory+lapse")
	info("after townsman (expect completion)")
	await wait(2.0)
	await shot("b_end")
	await talk("elder_ashby", "after completion (no cabin_told from her yet?)")
	info("after elder")
	await talk("elder_ashby", "again")
	await door(Vector2(651, 471), CAFE)
	await talk("henry_collins", "cafe memory after completion")
	info("after henry")
	await talk("henry_collins", "cafe again")
	info("end of route B")
	finish()


# ---------------------------------------------------------------- phase c: click targets

func c() -> void:
	settled_post_shed()
	await to_square()
	var s = cur()
	var ids := []
	for it in s.interactables:
		ids.append("%s@%s" % [it.id, str(it.pos)])
	say("interactables: " + ", ".join(PackedStringArray(ids)))
	# for every interactable, which item wins at foot / chest / head / just below; and pairs whose click rects overlap
	for it in s.interactables:
		var res: Array = []
		for off in [Vector2(0, 20), Vector2(0, 0), Vector2(0, -40), Vector2(0, -80), Vector2(0, -120), Vector2(-40, -60), Vector2(40, -60)]:
			var t: Dictionary = s.click_target(it.pos + off)
			var win := "none"
			for o in s.interactables:
				if o.pos == t.pos:
					win = o.id
			res.append("%s:%s" % [str(off), win])
		say("CLICKMAP %s -> %s" % [it.id, " ".join(PackedStringArray(res))])
	for i in s.interactables.size():
		for j in range(i + 1, s.interactables.size()):
			var a1: Dictionary = s.interactables[i]
			var b1: Dictionary = s.interactables[j]
			var ra := Rect2(a1.pos.x - 50, a1.pos.y - 130, 100, 160)
			var rb := Rect2(b1.pos.x - 50, b1.pos.y - 130, 100, 160)
			if ra.intersects(rb):
				say("OVERLAP %s & %s : %s" % [a1.id, b1.id, str(ra.intersection(rb))])
	# keyboard reach to the elder and the board, with the prompt text
	for id in ["elder_ashby", "noticeboard", "square_lamp"]:
		var it := item(id)
		await key_walk(it.pos + Vector2(0, -25), 12.0, 14.0)
		await wait(0.3)
		say("KEYWALK %s: player=%s nearby=%s prompt=[%s]" % [id, str(s.player.position), str(s.nearby.get("id", "")), prompt_text()])
		await shot("c_prompt_" + id)
	# actual clicks on the head of the elder / board / lamp from far away, to see what they reach
	for id in ["elder_ashby", "noticeboard", "square_lamp", "rose_west"]:
		var it := item(id)
		var head: Vector2 = it.pos + Vector2(0, -70)
		await click_walk(head)
		await wait(0.5)
		say("CLICKHEAD %s: dialogue=%s speaker=[%s] player=%s" % [id, str(dialogue_open()), (s.scene_dialogue._speaker_label.text if dialogue_open() else ""), str(s.player.position)])
		if dialogue_open():
			await read_dialogue(60.0, false, 0.8)
			await wait(1.0)
	info("end c")
	finish()


# ---------------------------------------------------------------- phase d: leave/reload mid-conversation, repeats

func d() -> void:
	settled_post_shed()
	await to_square()
	# Elder first talk: advance once, then try to walk / open map / click / Esc during the dialogue
	var it := item("elder_ashby")
	await click_walk(it.pos)
	await wait(0.4)
	say("dlg open=%s" % str(dialogue_open()))
	var p0: Vector2 = cur().player.position
	await hold_keys([KEY_D], 0.8)
	await hold_keys([KEY_W], 0.5)
	say("moved during dialogue? %s -> %s" % [str(p0), str(cur().player.position)])
	await click(Vector2(700, 300))
	say("after click-away: dlg=%s player=%s" % [str(dialogue_open()), str(cur().player.position)])
	await tap(KEY_M)
	say("after M: scene=%s dlg=%s" % [scene_name().get_file(), str(dialogue_open())])
	await tap(KEY_ESCAPE)
	await shot("d_after_esc_mid_dialogue")
	say("after Esc: scene=%s dlg=%s screen_open=%s" % [scene_name().get_file(), str(dialogue_open()), str(root.get_node("/root/HudEvents").screen_open)])
	if not dialogue_open() and root.get_node("/root/HudEvents").screen_open:
		await tap(KEY_ESCAPE)
	if dialogue_open():
		await tap(KEY_E)
	info("elder talk interrupted after one page (flag is set already?)")
	# simulate quitting here: the save was written when the talk began; reload from disk and re-enter
	save.save_game()
	notes.clear()
	save.load_game()
	save.state.pending_spawn = "from_map"
	await go_scene(TOWN)
	info("after reload")
	await talk("elder_ashby", "after reload")
	# lamp favour interrupted: the Townsman first, then the lamp talk, leave after one page, reload
	await talk("townsman_business", "memory+lapse")
	info("before lamp")
	var l := item("square_lamp")
	await click_walk(l.pos)
	await wait(0.4)
	say("lamp dlg open=%s speaker=[%s]" % [str(dialogue_open()), cur().scene_dialogue._speaker_label.text if dialogue_open() else ""])
	await tap(KEY_E)
	info("lamp talk started and advanced once; (flag written, notice pending)")
	save.save_game()
	notes.clear()
	save.load_game()
	save.state.pending_spawn = "from_map"
	await go_scene(TOWN)
	info("after reload mid lamp (lamp notice lost? favours_done)")
	await talk("square_lamp", "lamp after reload")
	await talk("square_lamp", "lamp after reload 2")
	info("end d")
	finish()


## Logs the click-walker's route to a target and whether it crosses the square's exit to the map (GATE_RECT).
func gate_check(target: Vector2, id: String) -> void:
	var s = cur()
	if s == null or s.get("click_walker") == null or s.get("GATE_RECT") == null:
		return
	var goals: Array[Vector2] = [target]
	var pts: Array[Vector2] = s.click_walker.route(s.player.position, goals)
	pts.push_front(s.player.position)
	var hit := false
	for i in range(pts.size() - 1):
		for k in 20:
			var p: Vector2 = pts[i].lerp(pts[i + 1], k / 19.0)
			if s.GATE_RECT.has_point(p):
				hit = true
	say("ROUTE to %s from %s: %d pts, crosses map-exit GATE_RECT=%s pts=%s" % [id, str(s.player.position), pts.size(), str(hit), str(pts)])


# ---------------------------------------------------------------- phase e: stuck-player investigation near the Townsman

func diag(tag: String) -> void:
	var s = cur()
	var feet_info: Array = []
	for c in s.get_children():
		if c is StaticBody2D and c.name.begins_with("Feet_"):
			feet_info.append("%s@%s" % [c.name, str(c.position)])
	say("DIAG %s: player=%s scripted=%s transitioning=%s dlg=%s screen_open=%s click_walking=%s feet=%s" % [tag, str(s.player.position), str(s.scripted), str(s.transitioning), str(dialogue_open()), str(root.get_node("/root/HudEvents").screen_open), str(s.click_walker.is_walking()), ", ".join(PackedStringArray(feet_info))])


func e() -> void:
	settled_post_shed()
	await to_square()
	await talk("elder_ashby", "first", false)
	await read_dialogue(60.0, false, 0.4)
	await wait(1.0)
	await talk("townsman_business", "memory", false)
	await read_dialogue(60.0, false, 0.4)
	await wait(1.5)
	diag("after townsman talk")
	for k in [KEY_A, KEY_W, KEY_S, KEY_D]:
		var p0: Vector2 = cur().player.position
		await hold_keys([k], 0.7)
		say("KEY %s moved %s -> %s" % [str(k), str(p0), str(cur().player.position)])
	diag("after keys")
	var p1: Vector2 = cur().player.position
	await click_walk(item("elder_ashby").pos)
	await wait(0.5)
	diag("after click to elder")
	say("click-walk moved %s -> %s dlg=%s speaker=[%s]" % [str(p1), str(cur().player.position), str(dialogue_open()), cur().scene_dialogue._speaker_label.text])
	if dialogue_open():
		await read_dialogue(30.0, false, 0.4)
	finish()


func f() -> void:
	settled_post_shed()
	await to_square()
	await talk("elder_ashby", "first", false)
	await read_dialogue(60.0, false, 0.4)
	await wait(0.8)
	for i in 7:
		await talk("townsman_business", "cycle %d" % i, false)
		if dialogue_open():
			await read_dialogue(60.0, false, 0.35)
		await wait(0.8)
		var moved_any := false
		var log_s := ""
		for k in [KEY_A, KEY_W, KEY_S, KEY_D]:
			var p0: Vector2 = cur().player.position
			await hold_keys([k], 0.5)
			var dmove: float = (cur().player.position - p0).length()
			log_s += " %d:%.0f" % [k, dmove]
			if dmove > 1.0:
				moved_any = true
		diag("cycle %d keys{%s} moved_any=%s" % [i, log_s, str(moved_any)])
		if not moved_any:
			say("FROZEN: player cannot move at all after talking")
			await shot("f_frozen")
	finish()
