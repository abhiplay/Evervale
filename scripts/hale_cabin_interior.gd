extends "res://scripts/exterior_home.gd"
## Inside the Hale cabin (EV-MQ-006 The Cabin on the Map, 007 Five Moments, 008 What Silas Hid; docs/FULL_GAME_BUILD_PLAN.md
## section 5). One painted room with four places to use: the table, the wall clock, the cabinet under the window
## and the mantel. What each one does follows the story, from the missions and the flags, never from the objective on
## show, because the player may use them in any order. The clock and the photographs on the mantel are drawn in code.
##
## Every one-off writes its flag in memory together with what it gives, and saves after that; _heal() gives again anything a save
## is missing. All words are placeholders, in the constants below.
##
## Later phases add a node through PHASE_SCRIPTS: actions that are not "cabin:..." go to the children's act(action). The evidence
## board (EV-MQ-011) takes over the table that way: while the table's action starts with "board:" this script leaves it alone.

const Puzzle = preload("res://scripts/puzzle.gd")
const PHASE_SCRIPTS := ["res://scripts/connection_board.gd"]

const PHOTOS := ["EV-PH-02", "EV-PH-03", "EV-PH-04", "EV-PH-05"]
const PUZZLE_PHOTOS := "EV-PZ-002"
const PUZZLE_CLOCK := "EV-PZ-003"
const NOTEBOOK := "silas_notebook"

## The places to use. pos is where Oliver stands, on open floor; art is the thing itself in the picture, so a click on it counts.
const SPOTS := {
	"cabin_table": {"pos": Vector2(760, 625), "art": Rect2(662, 430, 190, 175), "ring": Vector2(757, 482), "action": "cabin:study"},
	"cabin_clock": {"pos": Vector2(728, 345), "art": Rect2(700, 192, 56, 60), "ring": Vector2(728, 222), "action": "cabin:clock"},
	"cabin_chest": {"pos": Vector2(853, 365), "art": Rect2(809, 251, 88, 96), "ring": Vector2(853, 302), "action": "cabin:chest"},
	"cabin_mantel": {"pos": Vector2(395, 390), "art": Rect2(300, 180, 186, 186), "ring": Vector2(433, 219), "action": "cabin:mantel"},
}
const WINDOW_TRIGGER := Vector2(835, 360)
const WINDOW_REACH := 120.0
## The four panes of the window, and where the two behind him are in the glass: the hooded woman, and something much taller behind her.
const PANES := [Rect2(820.7, 165.2, 25.3, 23.2), Rect2(860.3, 165.2, 24.7, 23.2), Rect2(816.5, 201.0, 29.5, 22.8), Rect2(860.3, 201.0, 24.7, 22.8)]
## (Held here for good: a picture that is let go after _draw() shows as a flat box.)
const IN_GLASS := [[preload("res://assets/characters/forest_spirit/standing.png"), Rect2(861, 166, 23, 61), Color(0.1, 0.09, 0.2, 0.95)],
	[preload("res://assets/portraits/hooded_woman/neutral.png"), Rect2(817, 201, 29, 39), Color(0.55, 0.55, 0.45, 1.0)]]
const GLASS_CLOSER := 2.8
const WINDOW_RING := Vector2(853, 198)

## The prompt frame holds about 20 letters (InteractionPrompt).
const LABELS := {
	"table": "Table by the hearth", "notebook": "The notebook",
	"clock": "Wall clock", "clock_set": "Set the clock", "clock_take": "Open the clock",
	"chest": "Cabinet", "chest_open": "Open the cabinet",
	"mantel": "Photographs", "mantel_order": "Lay out the photos", "lantern": "Old lantern",
}
## What is said, by beat: a list of [speaker, line, line, ..].
const BEATS := {
	"study": [["Oliver", "Books, a mug, a candle still burning. Someone sits here."], ["Amelia", {"text": "Then it isn't abandoned at all.", "tense": "unease"}]],
	"study_again": [["Oliver", "Old books on plants, and the candle still burning."]],
	"clock": [["Oliver", "Stopped. Someone took the pendulum weight."]],
	"clock_done": [["Oliver", "A quarter past nine. The case behind the face is empty now."]],
	"letter": [["Oliver", {"text": "\"Meet me at the old bridge after the third bell.\" He never sent it.", "tense": "unease"}]],
	"chest": [["Oliver", "Locked. A small brass keyhole."]],
	"chest_open": [["Oliver", "The small key fits. There is a notebook inside, wrapped in cloth."], ["Amelia", "No name in it. Only an S at the foot of the last page."]],
	"chest_empty": [["Oliver", "Only the cloth is left inside."]],
	"photos": [["Oliver", "Four photographs and one empty frame. Our shed photograph would fit it."]],
	"mantel": [["Oliver", "The photographs stand along the mantel, beside the old lantern."]],
	"ordered": [
		["Amelia", "The garden, the cottage, the two men with the plant, the girl by the river.",
			"And last, a woman in a hood, outside this very cabin. That date can't be right."],
		["Oliver", "Behind the last frame, taped to the card: a small brass key."],
	],
	# Said between the order of the photographs and the key. The second is for a save in which Oliver has never spoken to him.
	"professor": [
		["Amelia", {"text": "Wait. The man with the notebook, in the third one. Oliver, that's the professor.", "emotion": "surprised", "tense": "shock"},
			{"text": "He told you he never knew them.", "emotion": "worried"}],
		["Oliver", {"text": "\"Before my time.\" And here he sits at Arthur's table, with the family right behind him.", "emotion": "thinking"},
			{"text": "There is writing on the back. \"Arthur, and\". The other name is scratched out.", "emotion": "neutral"}],
	],
	"professor_new": [
		["Amelia", {"text": "Wait. The man with the notebook, in the third one. I know that face.", "emotion": "surprised", "tense": "shock"},
			{"text": "That's the professor from the College. He has never said a word about the Hales.", "emotion": "worried"}],
		["Oliver", {"text": "There is writing on the back. \"Arthur, and\". The other name is scratched out.", "emotion": "thinking"}],
	],
	"notebook": [["Amelia", "\"Where the hours are kept.\" The clock, Oliver."]],
	"reflection": [
		["Amelia", "Oliver. Behind you, in the glass."],
		["Oliver", "There is no one here."],
		["Amelia", "There was. A woman in a hood. She was looking at the photographs.",
			{"text": "And something stood behind her. Taller than the door.", "emotion": "worried", "tense": "dread"}],
	],
	"lantern": [["Oliver", "There is still oil in it. We'll want a light."]],
}
## What Oliver finds out here by himself, told full screen like a talk.
const STORY_BEATS := ["letter", "photos"]
## The notice frame holds about 34 letters (NotificationSystem).
const NOTICE_ITEM := "Added: "
const NOTICE_TRAILS := "Map note: the old trails are open"

const RING_COLOUR := Color(0.95, 0.88, 0.65, 0.55)
const WOOD_DARK := Color("#2c170a")
const CLOCK_ART := preload("res://assets/cabin/props/wall_clock.png")
const SMALL_FRAME_ART := preload("res://assets/cabin/props/frame_small.png")
const SHED_FRAME_ART := preload("res://assets/cabin/props/frame_square.png")
const CABINET_ART := preload("res://assets/cabin/props/cabinet.png")
## The cabinet stands where the picture has a chest, and hides it. The lantern is painted on the mantel: once Oliver has taken it, a piece of the
## chimney beside it covers the place.
const CABINET := Rect2(809, 251, 88, 96)
const LANTERN_GONE := Rect2(330, 180, 31, 64)
const CHIMNEY_BESIDE := Vector2(366, 150)
const CLOCK_CENTRE := Vector2(728, 222)
const CLOCK_RADIUS := 21.0
## The four small frames on the mantel (EV-PH-02..05), and the bigger one over the frame painted in the picture: empty until the
## five photographs are in order, then it holds the one from the shed (EV-PH-01).
const SMALL_FRAMES := [Rect2(306, 211, 20, 26), Rect2(361, 211, 20, 26), Rect2(385, 211, 20, 26), Rect2(458, 211, 20, 26)]
const SHED_FRAME := Rect2(410, 197, 45, 45)

## When true a transition is recorded in last_go_to but the scene is not changed (tests).
var dry_run := false
var last_go_to := {}
var _timer := 0.0
var _rings: Array[Vector2] = []
var _drawn := ""
## How much of the two in the window glass is to be seen.
var in_glass := 0.0:
	set(value):
		in_glass = value
		queue_redraw()
var _solved_seen := ""
## The notebook has just been opened for the first time: Amelia speaks once it is closed.
var _notebook_open := false
## Small copies of the photographs for the frames, by evidence id (held here: a texture must outlive the drawing that uses it).
var _thumbs := {}


func _init() -> void:
	PICTURE_PATH = "res://assets/cabin/hale_cabin_interior.webp"
	COLLISION_DATA = "res://data/hale_cabin_interior_collision.json"
	IMAGE_SIZE = Vector2(1672, 941)
	# The picture shows the front wall and its door from outside, so he arrives just inside it, and leaves by stepping behind it:
	# the door is drawn over him (OCCLUDERS) while his feet are above its foot.
	SPAWN_DEFAULT = Vector2(755, 668)
	SPAWNS = {"from_W06": Vector2(755, 668)}
	OCCLUDERS = [Rect2(680, 681, 148, 169)]
	GATE_RECT = Rect2()
	EXITS = [{"rect": Rect2(690, 712, 130, 138), "scene": "res://scenes/woodland/W06.tscn", "spawn": "from_cabin"}]
	# The door leaf is 130 px tall in the picture; Oliver is drawn 641 px tall at scale 1, so this makes him about 110.
	PLAYER_SCALE = PlayerCharacter.scale_for(111)
	HAS_DOOR = false
	MAP_PLACE = "forest_cabin"
	SCENE_ID = "hale_cabin_interior"


func _ready() -> void:
	super()
	for id in SPOTS:
		interactables.append({"id": id, "pos": SPOTS[id].pos, "label": "", "action": SPOTS[id].action})
	for path in PHASE_SCRIPTS:
		if ResourceLoader.exists(path):
			add_child(load(path).new(self))
	HudEvents.item_view_requested.connect(_on_item_view)
	_heal()
	_tick()


## Every line, label and notice the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [LABELS, BEATS, NOTICE_ITEM, NOTICE_TRAILS]


# ---------------------------------------------------------------- the story so far

func _flag(key: String) -> bool:
	return SaveSystem.state.world_state.get(key, false) == true


func _has(item_id: String) -> bool:
	return int(SaveSystem.state.inventory.get(item_id, 0)) > 0


func _on(mission_id: String) -> bool:
	return MissionTracker.active_mission() == mission_id


## What using each place would do now: "look" when there is nothing more to it than its words.
func state_of(id: String) -> String:
	match id:
		"cabin_table":
			if _has(NOTEBOOK):
				return "notebook"
			return "study" if _on("EV-MQ-006") and not _flag("cabin_study_seen") else "look"
		"cabin_clock":
			if _flag("cabin_clock_opened"):
				return "look"
			if Puzzle.solved(PUZZLE_CLOCK):
				return "take"
			if _on("EV-MQ-008"):
				return "set"
			return "first" if _on("EV-MQ-006") and not _flag("cabin_clock_seen") else "look"
		"cabin_chest":
			if _flag("cabinet_opened"):
				return "look"
			if _has("cabinet_key"):
				return "open"
			return "first" if _on("EV-MQ-006") and not _flag("cabin_cabinet_seen") else "look"
		"cabin_mantel":
			if _on("EV-MQ-006") and not _flag("cabin_photos_taken"):
				return "photos"
			if _on("EV-MQ-007") and not Puzzle.solved(PUZZLE_PHOTOS):
				return "order"
			if _on("EV-MQ-011") and _flag("evflag_090_truth_understood") and not _has("lantern"):
				return "lantern"
	return "look"


func _label_of(id: String) -> String:
	var now := state_of(id)
	match id:
		"cabin_table":
			return LABELS.notebook if now == "notebook" else LABELS.table
		"cabin_clock":
			return LABELS.clock_take if now == "take" else LABELS.clock_set if now == "set" else LABELS.clock
		"cabin_chest":
			return LABELS.chest_open if now == "open" else LABELS.chest
	return LABELS.lantern if now == "lantern" else LABELS.mantel_order if now == "order" else LABELS.mantel


## True when the place has something the story still wants, so it gets a ring.
func _wanted(id: String) -> bool:
	var now := state_of(id)
	if now == "notebook":
		return _on("EV-MQ-008") and SaveSystem.state.opened_items.get(NOTEBOOK, false) != true
	return now != "look"


# ---------------------------------------------------------------- using things

func _do_action(action: String) -> void:
	if action.begins_with("cabin:"):
		act(action)
		return
	for child in get_children():
		if child.has_method("act") and String(child.act(action)) != "":
			return


## Uses one of the four places. Returns what happened (the state_of it was in), "" for an action that is not the cabin's.
func act(action: String) -> String:
	match action:
		"cabin:study":
			return _use_table()
		"cabin:clock":
			return _use_clock()
		"cabin:chest":
			return _use_chest()
		"cabin:mantel":
			return _use_mantel()
	return ""


func _use_table() -> String:
	var now := state_of("cabin_table")
	if now == "notebook":
		HudEvents.item_view_requested.emit(NOTEBOOK)
	elif now == "study":
		_grant("cabin_study_seen")
		_play("study")
	else:
		_play("study_again")
	return now


## The notebook is opened, at the table or from the inventory: the item viewer keeps no record of it, so it is kept here.
func _on_item_view(item_id: String) -> void:
	if item_id != NOTEBOOK or not _has(NOTEBOOK) or SaveSystem.state.opened_items.get(NOTEBOOK, false) == true:
		return
	SaveSystem.state.opened_items[NOTEBOOK] = true
	# Her line points at the clock, so there is none when the clock is already set.
	_notebook_open = not Puzzle.solved(PUZZLE_CLOCK)
	_progress()


func _use_clock() -> String:
	var now := state_of("cabin_clock")
	match now:
		"take":
			_grant("cabin_clock_opened", "letter_unsent", "EV-CL-006")
			_play("letter")
		"set":
			HudEvents.puzzle_requested.emit(PUZZLE_CLOCK)
		"first":
			_grant("cabin_clock_seen")
			_play("clock")
		_:
			_play("clock_done" if _flag("cabin_clock_opened") else "clock")
	return now


func _use_chest() -> String:
	var now := state_of("cabin_chest")
	match now:
		"open":
			_grant("cabinet_opened", NOTEBOOK, "EV-CL-005")
			_play("chest_open")
		"first":
			_grant("cabin_cabinet_seen")
			_play("chest")
		_:
			_play("chest_empty" if _flag("cabinet_opened") else "chest")
	return now


func _use_mantel() -> String:
	var now := state_of("cabin_mantel")
	match now:
		"photos":
			_grant("cabin_photos_taken")
			_play("photos")
		"order":
			HudEvents.puzzle_requested.emit(PUZZLE_PHOTOS)
		"lantern":
			_grant("cabin_lantern_taken", "lantern")
			_play("lantern")
		_:
			_play("mantel")
	return now


# ---------------------------------------------------------------- giving things

## Sets a flag together with the item and the clue that come with it. The flag and the item are written to the save as one; the
## clue has its own record, and _heal() adds whatever a save is missing.
func _grant(flag: String, item_id: String = "", clue_id: String = "") -> void:
	SaveSystem.state.world_state[flag] = true
	var new_item := item_id != "" and not _has(item_id)
	if new_item:
		SaveSystem.add_item(item_id)
	SaveSystem.save_game()
	if new_item:
		HudEvents.notification_requested.emit(NOTICE_ITEM + String(UiData.item(item_id).get("name", item_id)))
	if clue_id != "":
		SaveSystem.add_clue(clue_id)
	if flag == "cabin_photos_taken":
		for photo_id in PHOTOS:
			SaveSystem.discover_evidence(photo_id)
	_progress()


## Gives again what a save made in the middle of a grant lacks.
func _heal() -> void:
	for entry in [["cabin_photos_taken", "", ""], ["cabin_key_found", "cabinet_key", ""], ["cabinet_opened", NOTEBOOK, "EV-CL-005"],
			["cabin_clock_opened", "letter_unsent", "EV-CL-006"], ["cabin_lantern_taken", "lantern", ""]]:
		if not _flag(entry[0]):
			continue
		var whole: bool = (entry[1] == "" or _has(entry[1])) and (entry[2] == "" or SaveSystem.state.collected_clues.has(entry[2]))
		if entry[0] == "cabin_photos_taken":
			whole = PHOTOS.all(func(id): return SaveSystem.state.evidence.has(id))
		if not whole:
			_grant(entry[0], entry[1], entry[2])


## Something a mission reads has changed: moves the missions on, and gives what a finished one opens.
func _progress() -> void:
	SaveSystem.save_game()
	MissionTracker.update()
	_reward()


func _reward() -> void:
	var done: Array = SaveSystem.state.completed_missions
	var world: Dictionary = SaveSystem.state.world_state
	if done.has("EV-MQ-006") and not _flag("cabin_hub_rewarded"):
		world["cabin_hub_rewarded"] = true
		world["cabin_hub_open"] = true
		SaveSystem.save_game()
	reward_hid()


## What Silas Hid opens the old trails, once. It may end at the College as well as here (silas.gd).
static func reward_hid() -> void:
	var world: Dictionary = SaveSystem.state.world_state
	if not SaveSystem.state.completed_missions.has("EV-MQ-008") or world.get("silas_hid_rewarded", false) == true:
		return
	for flag in ["silas_hid_rewarded", "woodland_deep_open", "bridge_route_known", "storm_date_known"]:
		world[flag] = true
	SaveSystem.save_game()
	HudEvents.notification_requested.emit(NOTICE_TRAILS)


func _note_cutscene(id: String) -> void:
	if not SaveSystem.state.cutscenes_viewed.has(id):
		SaveSystem.state.cutscenes_viewed.append(id)


# ---------------------------------------------------------------- what is said

## Plays a beat, speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _look_in_glass() -> void:
	scripted = true
	click_walker.cancel()
	sprite.update_movement(Vector2.ZERO)
	var eye := Node2D.new()
	eye.position = player.position
	add_child(eye)
	camera.follow = eye
	var far: float = camera.closer
	var closer := func(k: float) -> void:
		camera.closer = k
		camera.fit()
	var there := create_tween().set_trans(Tween.TRANS_SINE).set_parallel(true)
	there.tween_property(eye, "position", WINDOW_RING - camera.follow_offset, 0.9)
	there.tween_method(closer, far, maxf(far, 1.0) * GLASS_CLOSER, 0.9)
	there.tween_callback(Music.tense.bind("shock")).set_delay(0.45) # its blow falls as they are seen
	there.tween_property(self, "in_glass", 1.0, 0.5).set_delay(0.7)
	there.chain().tween_interval(1.3)
	there.chain().tween_property(self, "in_glass", 0.0, 0.5)
	there.chain().tween_property(eye, "position", player.position, 0.7)
	there.tween_method(closer, maxf(far, 1.0) * GLASS_CLOSER, far, 0.7)
	await there.finished
	camera.follow = player
	eye.queue_free()
	_play("reflection")


func _play(beat: String) -> void:
	scripted = true
	var parts := parts_of(beat)
	scene_dialogue.conversation(parts)
	if beat in STORY_BEATS:
		scene_dialogue.story_moment()
	for part in parts:
		await scene_dialogue.say(part[0], part.slice(1))
	scripted = false


## The words of a beat. Over the photographs in their order they find the professor in the third one.
func parts_of(beat: String) -> Array:
	if beat != "ordered":
		return BEATS[beat]
	return [BEATS.ordered[0]] + BEATS["professor" if _flag("silas_asked") else "professor_new"] + BEATS.ordered.slice(1)


## True when nothing is on: no talk, no screen, no beat, no change of scene.
func _free() -> bool:
	return not (scripted or transitioning or scene_dialogue.is_open or HudEvents.screen_open)


# ---------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
	super(delta)
	_timer += delta
	if _timer >= 0.2:
		_timer = 0.0
		_tick()


func _tick() -> void:
	# The puzzle screen records a solve by itself; the missions follow it here.
	var solved_now := "%s %s" % [Puzzle.solved(PUZZLE_PHOTOS), Puzzle.solved(PUZZLE_CLOCK)]
	if solved_now != _solved_seen:
		_solved_seen = solved_now
		_progress()
	_reward()
	if _free():
		_auto_beats()
	for item in interactables:
		if SPOTS.has(item.id) and not String(item.action).begins_with("board:"):
			item["action"] = SPOTS[item.id].action
			item["label"] = _label_of(item.id)
	_update_drawing()


## The things that happen by themselves, one at a time, when nothing else is on.
func _auto_beats() -> void:
	if Puzzle.solved(PUZZLE_PHOTOS) and not _flag("cabin_key_found"):
		_note_cutscene("CS-012")
		_grant("cabin_key_found", "cabinet_key")
		_play("ordered")
	elif _notebook_open:
		_notebook_open = false
		_play("notebook")
	elif _flag("cabin_photos_taken") and not _flag("cabin_reflection_seen") and player.position.distance_to(WINDOW_TRIGGER) <= WINDOW_REACH:
		_note_cutscene("CS-011")
		_grant("cabin_reflection_seen")
		_look_in_glass()


## A click on the thing itself (the clock on the wall, the photographs) counts as a click on its place.
func click_target(point: Vector2) -> Dictionary:
	for id in SPOTS:
		if SPOTS[id].art.has_point(point):
			return {"pos": SPOTS[id].pos, "interact": true}
	return super(point)


func _go_to(scene_path: String, spawn: String) -> void:
	last_go_to = {"scene": scene_path, "spawn": spawn}
	if dry_run:
		transitioning = true
		SaveSystem.state.pending_spawn = spawn
		return
	super(scene_path, spawn)


# ---------------------------------------------------------------- drawing (over the picture and under Oliver)

func _update_drawing() -> void:
	_rings.clear()
	for id in SPOTS:
		if _wanted(id):
			_rings.append(SPOTS[id].ring)
	if _flag("cabin_photos_taken") and not _flag("cabin_reflection_seen"):
		_rings.append(WINDOW_RING)
	var now := "%s %s %s" % [_rings, _solved_seen, _flag("cabin_lantern_taken")]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(CABINET_ART, CABINET, false)
	if _flag("cabin_lantern_taken"):
		draw_texture_rect_region(load(PICTURE_PATH), LANTERN_GONE, Rect2(CHIMNEY_BESIDE, LANTERN_GONE.size))
	_draw_clock()
	if in_glass > 0.0:
		_draw_glass()
	for i in SMALL_FRAMES.size():
		_draw_frame(SMALL_FRAMES[i], PHOTOS[i], 2.5, SMALL_FRAME_ART)
	_draw_frame(SHED_FRAME, "EV-PH-01" if Puzzle.solved(PUZZLE_PHOTOS) else "", 6.5, SHED_FRAME_ART)
	for centre in _rings:
		draw_arc(centre, 30.0, 0.0, TAU, 48, RING_COLOUR, 2.0, true)


## The parts of the two that fall on the panes, so the bars and the curtains stay in front.
func _draw_glass() -> void:
	for who in IN_GLASS:
		var picture: Texture2D = who[0]
		var shade: Color = who[2]
		shade.a *= in_glass
		for pane: Rect2 in PANES:
			var part := pane.intersection(who[1])
			if part.has_area():
				var k: Vector2 = picture.get_size() / who[1].size
				draw_texture_rect_region(picture, part, Rect2((part.position - who[1].position) * k, part.size * k), shade)


func _draw_clock() -> void:
	draw_circle(CLOCK_CENTRE + Vector2(2, 3), CLOCK_RADIUS + 4.0, Color(0, 0, 0, 0.35))
	var reach := Vector2.ONE * (CLOCK_RADIUS + 5.0)
	draw_texture_rect(CLOCK_ART, Rect2(CLOCK_CENTRE - reach, reach * 2.0), false)
	# Stopped at twenty to five; set to a quarter past nine once the puzzle is solved.
	var minutes := 9 * 60 + 15 if Puzzle.solved(PUZZLE_CLOCK) else 4 * 60 + 40
	draw_line(CLOCK_CENTRE, CLOCK_CENTRE + Vector2.UP.rotated(TAU * minutes / 720.0) * 10.0, WOOD_DARK, 2.5, true)
	draw_line(CLOCK_CENTRE, CLOCK_CENTRE + Vector2.UP.rotated(TAU * (minutes % 60) / 60.0) * 15.5, WOOD_DARK, 1.5, true)
	draw_circle(CLOCK_CENTRE, 2.0, WOOD_DARK)


## A small frame on the mantel, with the photograph's own front in it, or empty.
func _draw_frame(rect: Rect2, photo_id: String, border: float, art: Texture2D) -> void:
	draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size), Color(0, 0, 0, 0.35))
	var inner := rect.grow(-border)
	draw_rect(inner, Color("#1d120a"))
	if photo_id != "":
		draw_texture_rect(_thumb(photo_id), inner, false)
	draw_texture_rect(art, rect, false)


## The photograph's front made small once, so it does not shimmer at the size of a frame.
func _thumb(photo_id: String) -> Texture2D:
	if not _thumbs.has(photo_id):
		var image: Image = (load(GameData.evidence[photo_id].front) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.resize(96, roundi(96.0 * image.get_height() / image.get_width()), Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		_thumbs[photo_id] = ImageTexture.create_from_image(image)
	return _thumbs[photo_id]
