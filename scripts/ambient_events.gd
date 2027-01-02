extends Node2D
## The optional small things of the story (WP8, docs/FULL_GAME_BUILD_PLAN.md section 11). No quest needs any of them, none can fail or be used up,
## and none stands on a way the story takes. A child of the scenes it has something for (no class_name; load it by path): W06, W13 and W18 through
## the "scripts" key of their data, and the Town square, the Community Garden, the cottage front and the ground floor by one line each.
##
## What is offered follows the missions and flags alone (offered()). E is handled here, because not every scene passes unknown actions on; act()
## does the same for the scenes that do, and for the tests. All words and drawings are placeholders.

const Puzzle = preload("res://scripts/puzzle.gd")
const River = preload("res://scripts/river_crossing.gd")
const Garden = preload("res://scripts/living_garden.gd")
const UiData = preload("res://scripts/ui/ui_data.gd")

const HINT_PUZZLE := "EV-PZ-003"
const PREFIX := "ambient:"
const PACT := "evflag_094_new_pact"

## Things to use: the scene, where Oliver stands and the prompt (about 20 letters).
const SPOTS := {
	"shelter": {"in": "woodland_W06", "pos": Vector2(862, 612), "label": "Under the eaves"},
	"scent": {"in": "woodland_W06", "pos": Vector2(598, 604), "label": "Coco"},
	"bottle": {"in": "woodland_W13", "pos": Vector2(862, 532), "label": "Bottle in the water"},
	"house": {"in": "town_square", "pos": Vector2(735, 508), "label": "Boarded-up window"},
	"token": {"in": "community_garden", "pos": Vector2(690, 240), "label": "Something in the bed"},
	"apple": {"in": "home_floor1", "pos": Vector2(1012, 745), "label": "Bowl of fruit"},
	"honey": {"in": "home_floor1", "pos": Vector2(1180, 742), "label": "Honey on the shelf"},
}
## Where a click means one of them although its picture lies beside the spot: the bowl, the bottle, the window and the bed.
const PICTURES := {
	"apple": Rect2(912, 700, 62, 60),
	"bottle": Rect2(858, 578, 54, 46),
	"house": Rect2(640, 0, 46, 84),
	"token": Rect2(566, 110, 92, 184),
}
## Things of the scene itself that are borrowed for a while: the light on the trail north of the cabin, and Coco at home.
const TRAIL := "W06_north_trail"
const LABEL_TRAIL := "Trail north"
const LABEL_LIGHT := "A light on the trail"
const COCO := "coco"
const COCO_LABELS := {"pet": "Pet", "apple": "Roll her the apple", "honey": "Show her the honey", "slip": "What has she got?"}

## A pick-up: the flag, the item and, for what Coco is given, the care it becomes.
const GIFTS := {
	"token": {"flag": "soil_token_found", "item": "soil_token"},
	"apple": {"flag": "kitchen_apple_taken", "item": "apple", "care": "apple"},
	"honey": {"flag": "kitchen_honey_taken", "item": "honey_jar", "care": "honey"},
	"slip": {"flag": "coco_slip_found", "item": "coco_slip"},
}
const CARES := ["pet", "apple", "honey"]

const VOICE_AT := Vector2(950, 745)
const VOICE_REACH := 60.0
## What calls, by the stream below the rocks (forest_spirit.gd), and Coco, who stays back where the path bends.
const SPIRIT_AT := Vector2(455, 800)
const COCO_WAITS := Vector2(672, 470)
const NOTICE_ITEM := "Added: "

## What is said, by beat: a list of [speaker, line, line, ..].
const BEATS := {
	"light": [["Oliver", "A light, far up the trail. Somebody is holding a lantern."], ["Amelia", "Hello? Who is there?"], ["Oliver", {"text": "It has gone out. No footsteps, nothing.", "tense": "unease"}]],
	"shelter": [["Oliver", "The roof comes out far enough to keep the rain off. The ground is dry here."], ["Amelia", "Then we know where to wait if the weather turns."]],
	"scent_first": [["Amelia", "Coco! Did you follow us all the way out here?"]],
	"scent_boat": [["Oliver", "She keeps sniffing toward the river. Something about that old rowing boat, at the fisherman's dock."]],
	"scent_machete": [["Oliver", "Now she keeps looking up the trail. The old camp, maybe. Somebody left things there."]],
	"bottle": [["Oliver", "A bottle, with a note rolled up in it.", "\"The best fish are by the third post. Put the rod back when you are done, and leave a lamp lit for whoever comes next.\"",
		"No name. I will put it back where it was."]],
	"voice": [["A familiar voice", {"text": "Oliver? I found something. Down here.", "tense": "dread"}], ["Amelia", "I am right beside you. That was not me."]],
	"voice_after": [["Oliver", {"text": "There, by the stream. Something was standing there. It called me with your voice.", "emotion": "worried"}],
		["Amelia", {"text": "Look at Coco. She won't come one step nearer.", "emotion": "worried"}],
		["Oliver", "Then we leave it, and go back to the path."]],
	"house": [["Oliver", "One window above the café is boarded up. All the others have a light in them.",
		"I asked who used to live there. Everyone was sure they knew, and nobody could say the name."]],
	"token": [["Oliver", "A little disc of baked clay, pushed into the soil. There is a leaf pressed into one side.", "Someone marked this bed as theirs."]],
	"apple": [["Oliver", "One of Evelyn's apples. Coco has been watching the bowl."]],
	"honey": [["Oliver", "Evelyn's honey. Coco always comes when a lid is opened."]],
	"bloom": [["Amelia", "Wait. Hold that one up to the light.", "It is drawn in the journal from the shed. The roots curl just like this.", "I have never seen it in any of my own books, and here it is, in flower."]],
	"care_apple": [["Oliver", "Coco bats the apple across the floor and chases it under the table."]],
	"care_honey": [["Oliver", "Coco sniffs all the way round the jar, sneezes, and sits down on my foot."]],
	"slip": [["Oliver", "Coco has a folded slip of paper under her paw. It is Silas's writing. It must have dropped out of the notebook."]],
}

const GLOW_AT := Vector2(1560, 34)
const BOTTLE_ART := preload("res://assets/environments/woodland/props/note_bottle.png")
const BOTTLE_AT := Vector2(884, 602)
const COCO_ART := "res://assets/characters/coco_walk/coco_idle_%s.png"

var scene
var _timer := 0.0
var _time := 0.0
var _drawn := ""
var _coco: Sprite2D
var _was_talking := false


func _init(owner_scene = null) -> void:
	scene = owner_scene
	name = "AmbientEvents"


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	_heal()
	_tick()


## Every line, label and notice the player can read here.
static func all_text() -> Array:
	return [SPOTS.values().map(func(spot): return spot.label), LABEL_LIGHT, COCO_LABELS, BEATS, NOTICE_ITEM]


# ---------------------------------------------------------------- the story so far

static func _flag(id: String) -> bool:
	return SaveSystem.state.world_state.get(id, false) == true


static func _done(mission: String) -> bool:
	return SaveSystem.state.completed_missions.has(mission)


static func cares() -> Array:
	return SaveSystem.state.world_state.get("coco_cares", [])


## The optional find that Coco has noticed: "boat", "machete", or "" when there is none now.
static func scent() -> String:
	if River.is_started() and not _flag("river_tool_taken"):
		return "boat"
	return "machete" if Garden.is_started() and not Garden.has_item("machete") else ""


## Whether a thing is there now, from the missions and flags alone.
func offered(id: String) -> bool:
	match id:
		"light":
			return _done("EV-MQ-006") and not _flag("finale_met") and not _flag("distant_lantern_seen")
		"shelter":
			return _done("EV-MQ-006")
		"scent":
			return scent() != ""
		"bottle":
			return true
		"voice":
			return Garden.is_started() and not _flag(PACT) and not _flag("ambient_voice_heard")
		"house":
			# The square has other things to look at on lantern evening.
			return _done("EV-MQ-004") and (not _flag(PACT) or _flag("ending_seen"))
		"token":
			return _done("EV-MQ-003") and not _flag("soil_token_found")
		"apple", "honey":
			return _done("EV-MQ-003") and scene.settled and not _flag(GIFTS[id].flag)
		"bloom":
			return MissionTracker.active_mission() in ["EV-MQ-010", "EV-MQ-011"] and not _flag(PACT) and not _flag("bloom_noticed") \
					and SaveSystem.state.collected_clues.has("EV-CL-004") and Garden.PLANTS.any(Garden.has_item)
	return false


## What Coco would do at home now: "slip", "apple", "honey" or "pet".
func coco_now() -> String:
	if CARES.all(func(care): return care in cares()) and MissionTracker.active_mission() == "EV-MQ-008" \
			and not Puzzle.solved(HINT_PUZZLE) and not _flag(GIFTS.slip.flag):
		return "slip"
	for care in ["apple", "honey"]:
		if Garden.has_item(GIFTS[care].item) and not care in cares():
			return care
	return "pet"


# ---------------------------------------------------------------- frame

func _process(delta: float) -> void:
	_was_talking = scene.scene_dialogue.is_open
	if _drawn.begins_with("light"):
		_time += delta
		queue_redraw()


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.2:
		_timer = 0.0
		_tick()


func _item(id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("id", "") == id:
			return item
	return {}


## The scenes rebuild their lists of interactables, so everything is looked up by id each time.
func _tick() -> void:
	for id in SPOTS:
		if SPOTS[id].in != scene.SCENE_ID:
			continue
		var item := _item("ambient_" + id)
		var wanted := offered(id)
		if wanted and item.is_empty():
			scene.interactables.append({"id": "ambient_" + id, "pos": SPOTS[id].pos, "label": SPOTS[id].label, "action": PREFIX + id})
		elif not wanted and not item.is_empty():
			scene.interactables.erase(item)
	var now := ""
	match scene.SCENE_ID:
		"woodland_W06":
			var light := offered("light")
			now = "light" if light else ""
			_borrow_trail(light)
			_show_coco(offered("scent"))
		"woodland_W13":
			now = "bottle"
		"woodland_W18":
			if offered("voice") and _coco == null:
				_coco = _make_coco("south", COCO_WAITS)
			if offered("voice") and _free() and scene.player.position.distance_to(VOICE_AT) <= VOICE_REACH:
				_hear_voice()
		"exterior_home":
			if offered("bloom") and _free():
				_once("bloom_noticed", "bloom")
		"home_floor1":
			# Until the house is settled, petting her is part of A New Home and stays as it is.
			var coco := _item(COCO)
			if scene.settled and not coco.is_empty():
				coco["action"] = PREFIX + COCO
				coco["label"] = COCO_LABELS[coco_now()]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _borrow_trail(light: bool) -> void:
	var trail := _item(TRAIL)
	if trail.is_empty():
		return
	if light:
		trail["action"] = PREFIX + "light"
		trail["label"] = LABEL_LIGHT
	elif trail.action == PREFIX + "light":
		trail["action"] = "talk:" + TRAIL
		trail["label"] = LABEL_TRAIL


func _show_coco(here: bool) -> void:
	if here and _coco == null:
		_coco = _make_coco("east", SPOTS.scent.pos + Vector2(-34, 2))
		_coco.add_to_group(DialogueStage.PETS)
		_coco.set_meta("talk_id", "ambient_scent")
	elif not here and _coco != null:
		_coco.queue_free()
		_coco = null


func _make_coco(way: String, at: Vector2) -> Sprite2D:
	var cat := Sprite2D.new()
	cat.texture = load(COCO_ART % way)
	cat.scale = Vector2.ONE * 0.26 * (scene.PLAYER_SCALE / 0.16)
	cat.offset = Vector2(0, -80)
	cat.position = at
	scene.add_figure(cat)
	return cat


## The voice, then a look at what has called, then what they make of it.
func _hear_voice() -> void:
	_mark("ambient_voice_heard")
	await _say(BEATS.voice)
	scene.scripted = true
	var spirit = load("res://scripts/forest_spirit.gd").new(scene, SPIRIT_AT)
	scene.add_figure(spirit)
	await spirit.look()
	Music.tense("shock")
	await spirit.come()
	await get_tree().create_timer(1.1).timeout
	await spirit.go()
	await spirit.look_away()
	spirit.queue_free()
	_say(BEATS.voice_after)


## True when nothing is on: no talk, no screen, no beat, no change of scene.
func _free() -> bool:
	return not (scene.scripted or scene.transitioning or scene.scene_dialogue.is_open or HudEvents.screen_open)


# ---------------------------------------------------------------- what is done

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or _was_talking or not _free() or scene.nearby.has("side"): # a side quest has the word (side_quests.gd)
		return
	var action := String(scene.nearby.get("action", ""))
	if action.begins_with(PREFIX):
		get_viewport().set_input_as_handled()
		act(action)


## A click on the picture of a thing walks to where it is used.
func click_target(point: Vector2):
	for id in PICTURES:
		if SPOTS[id].in == scene.SCENE_ID and offered(id) and PICTURES[id].has_point(point):
			return SPOTS[id].pos
	return null


## Returns what happened, or "" for an action that is not this node's.
func act(action: String) -> String:
	if not action.begins_with(PREFIX):
		return ""
	var id := action.trim_prefix(PREFIX)
	if id == COCO:
		return _coco_at_home()
	if not offered(id):
		return "nothing"
	match id:
		"light":
			_once("distant_lantern_seen", "light")
		"scent":
			scene.scene_dialogue.stage.about = "ambient_scent" # Coco is seen close up
			var parts: Array = BEATS["scent_" + scent()]
			if not _flag("coco_scent_met"):
				_mark("coco_scent_met")
				parts = BEATS.scent_first + parts
			_say(parts)
		"token", "apple", "honey":
			_grant(id)
			_say(BEATS[id])
		_:
			_say(BEATS[id])
	_tick()
	return id


## Coco at home: three small kindnesses, each once, and then what she has found. Petting her is always possible.
func _coco_at_home() -> String:
	var now := coco_now()
	scene.scene_dialogue.stage.about = COCO
	if now == "slip":
		_grant("slip")
		_say(BEATS.slip + [["Amelia", "\"%s\"" % Puzzle.definition(HINT_PUZZLE).hints[0]]])
	else:
		if not now in cares():
			SaveSystem.state.world_state["coco_cares"] = cares() + [now]
			if GIFTS.has(now):
				SaveSystem.remove_item(GIFTS[now].item)
			SaveSystem.save_game()
		if now == "pet":
			_say([[_item(COCO).get("speaker", "")] + Array(_item(COCO).get("lines", []))])
		else:
			_say(BEATS["care_" + now])
	_tick()
	return now


func _mark(flag: String) -> void:
	SaveSystem.state.world_state[flag] = true
	SaveSystem.save_game()


func _once(flag: String, beat: String) -> void:
	_mark(flag)
	_say(BEATS[beat])


## The flag and the item are written to the save as one.
func _grant(id: String) -> void:
	SaveSystem.state.world_state[GIFTS[id].flag] = true
	SaveSystem.add_item(GIFTS[id].item)
	SaveSystem.save_game()
	HudEvents.notification_requested.emit(NOTICE_ITEM + String(UiData.item(GIFTS[id].item).get("name", "")))


## Gives again what a save lacks: a thing that was taken, is not held and was not given to Coco.
func _heal() -> void:
	for id in GIFTS:
		if _flag(GIFTS[id].flag) and not Garden.has_item(GIFTS[id].item) and not GIFTS[id].get("care", "") in cares():
			SaveSystem.add_item(GIFTS[id].item)
			SaveSystem.save_game()


## Speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _say(parts: Array) -> void:
	scene.scripted = true
	scene.scene_dialogue.conversation(parts)
	for part in parts:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false
	scene.scene_dialogue.stage.about = ""


# ---------------------------------------------------------------- drawing (placeholders)

func _draw() -> void:
	if _drawn == "light":
		var breath := 1.0 + 0.08 * sin(_time * 2.3)
		for i in 12:
			draw_circle(GLOW_AT, (50.0 - i * 3.8) * breath, Color(1.0, 0.72, 0.32, 0.02 + i * 0.007), true, -1.0, true)
		draw_circle(GLOW_AT, 5.0, Color(1.0, 0.92, 0.66, 0.95), true, -1.0, true)
	elif _drawn == "bottle":
		var size := Vector2(52, 52.0 * BOTTLE_ART.get_height() / BOTTLE_ART.get_width())
		draw_texture_rect(BOTTLE_ART, Rect2(BOTTLE_AT - size / 2.0, size), false)
