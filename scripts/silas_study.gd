extends "res://scripts/coast_scene.gd"
## Professor Wren's study in the College, reached through the big door of the courtyard (college.gd). The door is shut until Oliver has shown him
## the photograph (silas_confronted). From then on he keeps out of their way (Silas.hides()), and the door stands open a crack.
##
## While he hides, Oliver and Amelia can look through the room: SPOTS, each with the flag study_<id> once it has been looked at. The
## drawer marked Hale gives the key of the trunk (study_drawer), and when the trunk is open (study_trunk) somebody comes up the stairs,
## stands outside the door and goes away again (study_steps). A note is left in the doorway (study_searched). None of it is needed for the
## missions. Once his last letter is found (EV-CL-008) there is nothing left to search for, and the same things are only looked at (CALM).
## The story it belongs to: docs/STORY_CANON.md.

const Silas = preload("res://scripts/silas.gd")
const MAN := preload("res://assets/characters/npcs/silas_wren_stand.png")

## id: where Oliver stands for it, what it is called, and where its glint is in the picture.
const SPOTS := {
	"armchair": {"pos": Vector2(800, 380), "label": "Armchair", "glint": Vector2(806, 262)},
	"map": {"pos": Vector2(556, 340), "label": "Map on the wall", "glint": Vector2(606, 92)},
	"drawer": {"pos": Vector2(312, 340), "label": "Plant drawers", "glint": Vector2(338, 180)},
	"book": {"pos": Vector2(760, 690), "label": "Open field book", "glint": Vector2(795, 468)},
	"frame": {"pos": Vector2(950, 690), "label": "Picture frame", "glint": Vector2(956, 500)},
	"basket": {"pos": Vector2(1075, 660), "label": "Waste basket", "glint": Vector2(1052, 560)},
	"coat": {"pos": Vector2(1390, 440), "label": "Coat", "glint": Vector2(1462, 330)},
	"trunk": {"pos": Vector2(1420, 660), "label": "Trunk", "glint": Vector2(1457, 566)},
}
const NOTE := {"id": "note", "pos": Vector2(800, 800), "label": "Note on the floor"}
## What is said, by beat: a list of [speaker, line, line, ..].
const BEATS := {
	"enter": [
		["Oliver", {"text": "Professor?", "emotion": "neutral"}],
		["Amelia", {"text": "He was at that window a minute ago. Where did he go?", "emotion": "worried", "tense": "unease"}],
		["Oliver", {"text": "Two minutes. We look, and we put everything back.", "emotion": "determined"}],
	],
	"armchair": [
		["Oliver", {"text": "Still warm. He was sitting here.", "emotion": "thinking"}],
		["Amelia", {"text": "You can see the whole courtyard from it. He was watching us, Oliver.", "emotion": "worried", "tense": "unease"}],
	],
	"map": [
		["Oliver", {"text": "Four pins. The garden shed. The cabin. The old bridge.", "emotion": "thinking"}],
		["Amelia", {"text": "And that one is our house.", "emotion": "surprised", "tense": "unease"}],
		["Oliver", {"text": "And a red ring, far up in the deep woods. He hasn't written what is there.", "emotion": "thinking"}],
	],
	"drawer": [
		["Oliver", {"text": "A plant's name on every drawer. Fern, foxglove, hazel... And one that only says \"Hale\".", "emotion": "thinking"}],
		["Amelia", {"text": "There's no plant in it. Just a small key.", "emotion": "surprised"}],
	],
	"book": [
		["Oliver", {"text": "Pressed flowers, and his notes. And in between, once a week, the same line.", "emotion": "thinking"},
			{"text": "\"Went up. Left bread and candles.\"", "emotion": "neutral", "tense": "unease"}],
		["Amelia", {"text": "Left them for whom?", "emotion": "worried"}],
	],
	"frame": [
		["Oliver", {"text": "He keeps its face to his own chair. Two young men on the cabin step, laughing. Him and Arthur Hale.", "emotion": "thinking"}],
		["Amelia", {"text": "There's something on the back. \"Forgive me.\"", "emotion": "worried", "tense": "dread"}],
	],
	"basket": [
		["Oliver", {"text": "Letters, all torn across. They begin the same way. \"Arthur, I must tell you where\"", "emotion": "thinking"}],
		["Amelia", {"text": "Where what?", "emotion": "surprised"}],
		["Oliver", {"text": "They all stop there.", "emotion": "worried", "tense": "unease"}],
	],
	"coat": [
		["Oliver", {"text": "Damp, and clay up to the hem. Grey clay, from the river.", "emotion": "thinking"}],
		["Amelia", {"text": "He told us to keep away from that bridge. He's been there himself. Today.", "emotion": "worried", "tense": "unease"}],
	],
	"locked": [["Oliver", {"text": "Locked. That's a good lock, for an old trunk in a study.", "emotion": "thinking"}]],
	"trunk": [
		["Oliver", {"text": "The key fits. Candles. Matches. Tins of soup. A wool blanket, folded.", "emotion": "surprised"}],
		["Amelia", {"text": "All of it packed to be carried. This isn't for him.", "emotion": "thinking"}],
		["Oliver", {"text": "Then who is he taking it to?", "emotion": "worried", "tense": "unease"}],
	],
	"listen": [["Amelia", {"text": "Oliver. Somebody's on the stairs.", "emotion": "surprised"}]],
	"gone": [
		["Oliver", {"text": "He stood right outside. And he went away again.", "emotion": "worried"}],
		["Amelia", {"text": "There's something on the floor, in the doorway.", "emotion": "surprised"}],
	],
	"note": [
		["Oliver", {"text": "\"You should have asked me. S.\"", "emotion": "neutral", "tense": "dread"}],
		["Amelia", {"text": "He knew we were in here. He could have come in and stopped us.", "emotion": "worried"}],
		["Oliver", {"text": "And he didn't. I think he wanted it found.", "emotion": "thinking"}],
	],
}
## What the same things are once there is nothing to search for.
const CALM := {
	"armchair": "The best view of the gate in the whole College.",
	"map": "The pins are still in, and the red ring. He hasn't taken the map down.",
	"drawer": "A drawer for every plant in the valley, and one for a friend.",
	"book": "Pressed flowers, and his small neat writing.",
	"frame": "The two of them, laughing. He has it where he can see it.",
	"basket": "Reports, this time. He is a hard marker.",
	"coat": "Dry, and brushed.",
	"trunk": "Not locked any more.",
}
## The pins in the map, in picture pixels.
const PINS := [Vector2(508, 168), Vector2(497, 94), Vector2(541, 128), Vector2(566, 186)]
## Where the man outside stands, how big his shadow falls into the room, and the one of his standing pictures it is made of.
const SHADOW_FEET := Vector2(800, 915)
const SHADOW_SIZE := Vector2(190, 300)
const MAN_FRONT := Rect2(0, 0, 291, 291)
const STEPS := 7
const STEP_TIME := 0.52

var _marks: Node2D
var _glints := {}
var _shadow := 0.0
var _busy := false
var _wait := 0.9
## Tests set this, to hear the whole visit in a moment.
var hurry := 1.0


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/silas_study.png"
	COLLISION_DATA = "res://data/silas_study_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(147)
	PLAYER_SPEED = 180.0
	SPAWN_DEFAULT = Vector2(800, 780)
	SPAWN_FROM_MAP = Vector2(800, 780)
	SPAWNS = {
		"from_college": Vector2(800, 780),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # not on the town map: the way in is from the courtyard
	EXITS = [
		{"rect": Rect2(690, 872, 220, 48), "scene": "res://scenes/College.tscn", "spawn": "from_study"},
	]
	TALL = [
		{"name": "Chair", "sort": 500.0, "outline": [
			Vector2(738, 345), Vector2(752, 336), Vector2(778, 335), Vector2(792, 329), Vector2(806, 335), Vector2(832, 336),
			Vector2(846, 345), Vector2(843, 400), Vector2(850, 420), Vector2(734, 420), Vector2(742, 400),
		]},
		{"name": "Desk", "sort": 655.0, "outline": [
			Vector2(558, 420), Vector2(570, 418), Vector2(575, 420), Vector2(620, 411), Vector2(638, 420), Vector2(660, 420), Vector2(640, 375),
			Vector2(648, 366), Vector2(672, 392), Vector2(680, 426), Vector2(708, 420), Vector2(912, 420), Vector2(900, 408), Vector2(902, 386),
			Vector2(936, 378), Vector2(974, 390), Vector2(978, 408), Vector2(962, 420), Vector2(1006, 420), Vector2(1018, 545), Vector2(1014, 656),
			Vector2(556, 656), Vector2(550, 545),
		]},
		{"name": "Basket", "sort": 622.0, "outline": [
			Vector2(1016, 548), Vector2(1034, 534), Vector2(1066, 532), Vector2(1086, 548), Vector2(1078, 612), Vector2(1062, 625),
			Vector2(1036, 624), Vector2(1024, 612),
		]},
		{"name": "CoatStand", "sort": 445.0, "outline": [
			Vector2(1433, 166), Vector2(1446, 160), Vector2(1464, 182), Vector2(1467, 152), Vector2(1476, 145), Vector2(1485, 152), Vector2(1486, 182),
			Vector2(1504, 162), Vector2(1517, 172), Vector2(1508, 192), Vector2(1496, 208), Vector2(1503, 300), Vector2(1502, 364), Vector2(1482, 372),
			Vector2(1482, 408), Vector2(1496, 440), Vector2(1488, 448), Vector2(1464, 428), Vector2(1434, 448), Vector2(1425, 440), Vector2(1456, 408),
			Vector2(1456, 368), Vector2(1421, 360), Vector2(1434, 240), Vector2(1446, 206), Vector2(1436, 192),
		]},
		{"name": "Trunk", "sort": 640.0, "outline": [
			Vector2(1440, 472), Vector2(1546, 463), Vector2(1592, 600), Vector2(1580, 714), Vector2(1474, 714), Vector2(1434, 570),
		]},
		{"name": "RailLeft", "sort": 905.0, "outline": [
			Vector2(0, 822), Vector2(620, 822), Vector2(620, 796), Vector2(682, 794), Vector2(684, 818), Vector2(695, 820), Vector2(695, 900), Vector2(0, 900),
		]},
		{"name": "RailRight", "sort": 905.0, "outline": [
			Vector2(904, 820), Vector2(916, 818), Vector2(916, 796), Vector2(978, 794), Vector2(978, 822), Vector2(1600, 822), Vector2(1600, 900), Vector2(904, 900),
		]},
	]
	LOOKS = [
		{"id": "books", "pos": Vector2(1135, 340), "lines": ["Ferns, mosses, rivers. Not one book about people."]},
		{"id": "letters", "pos": Vector2(605, 690), "lines": ["Three letters, sealed. None of them has a name on it."]},
		{"id": "workbench", "pos": Vector2(246, 600), "lines": ["Ferns under glass, and a violet that has kept its colour."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "college"
	SCENE_ID = "silas_study"


func _ready() -> void:
	super()
	_marks = Node2D.new()
	_marks.name = "StudyMarks"
	_marks.z_index = -5 # over the picture, under everyone in the room
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	for id in SPOTS:
		interactables.append({"id": id, "pos": SPOTS[id].pos, "label": SPOTS[id].label, "action": "study:" + id, "lines": [CALM[id]], "speaker": "Oliver"})
	_refresh()


## Every line, label and remark the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [SPOTS, NOTE, BEATS, CALM]


static func _flag(key: String) -> bool:
	return SaveSystem.state.world_state.get(key, false) == true


## The door of the study stands open: while he hides from them, and for good once he has told them everything.
static func is_open() -> bool:
	return Silas.hides() or _flag("silas_confessed")


## There is something to search for.
static func searching() -> bool:
	return Silas.hides()


func _mark(flag: String) -> void:
	SaveSystem.state.world_state[flag] = true
	SaveSystem.save_game()


func _free() -> bool:
	return not (_busy or scripted or transitioning or scene_dialogue.is_open or HudEvents.screen_open)


func _physics_process(delta: float) -> void:
	super(delta)
	_wait = maxf(0.0, _wait - delta)
	if _wait > 0.0 or not searching() or not _free():
		return
	if not _flag("study_entered"):
		_mark("study_entered")
		_say(BEATS.enter)
	elif _flag("study_trunk") and not _flag("study_steps"):
		_hear_steps()


func _do_action(action: String) -> void:
	if not action.begins_with("study:"):
		super(action)
	elif _free():
		look_at_spot(action.trim_prefix("study:"))


## Looks at one of the things. Returns the beat that is played, "" for a calm look.
func look_at_spot(id: String) -> String:
	if id == NOTE.id:
		_mark("study_searched")
		_refresh()
		_say(BEATS.note)
		return id
	if not searching():
		scene_dialogue.say("Oliver", [CALM[id]])
		return ""
	if id == "trunk" and not _flag("study_drawer"):
		_say(BEATS.locked)
		return "locked"
	var first := not _flag("study_" + id)
	_mark("study_" + id)
	_refresh()
	_say(BEATS[id] if first else _quietly(BEATS[id]))
	return id


## The same words without their sounds, for looking at a thing again.
func _quietly(parts: Array) -> Array:
	var out := parts.duplicate(true)
	for part in out:
		for line in part.slice(1):
			line.erase("tense")
	return out


## The glints, the note and its interaction, from the flags.
func _refresh() -> void:
	for id in SPOTS:
		var wanted: bool = searching() and not _flag("study_" + id)
		if wanted and not _glints.has(id):
			_glints[id] = Glint.new()
			_glints[id].position = SPOTS[id].glint
			_glints[id].scale = Vector2.ONE * 0.8
			add_child(_glints[id])
		elif not wanted and _glints.has(id):
			_glints[id].queue_free()
			_glints.erase(id)
	var there := note_lies_there()
	var item := _item_by_id(NOTE.id)
	if there and item.is_empty():
		interactables.push_front({"id": NOTE.id, "pos": NOTE.pos, "label": NOTE.label, "action": "study:" + NOTE.id})
	elif not there and not item.is_empty():
		interactables.erase(item)
	_marks.queue_redraw()


func note_lies_there() -> bool:
	return searching() and _flag("study_steps") and not _flag("study_searched")


func _item_by_id(id: String) -> Dictionary:
	for item in interactables:
		if item.id == id:
			return item
	return {}


## Somebody comes up the stairs, stands outside with his shadow in the room, and goes away again.
func _hear_steps() -> void:
	_busy = true
	scripted = true
	Music.tense("dread")
	await scene_dialogue.say(BEATS.listen[0][0], BEATS.listen[0].slice(1))
	sprite.face(SHADOW_FEET - player.position)
	for i in STEPS:
		SceneSounds.play("step_wood", lerpf(0.25, 0.95, float(i) / (STEPS - 1)))
		if i == STEPS - 3:
			_fall_in(1.0, STEP_TIME * 3.0)
		await get_tree().create_timer(STEP_TIME * hurry).timeout
	await get_tree().create_timer(2.4 * hurry).timeout
	_fall_in(0.0, STEP_TIME * 2.5)
	for i in STEPS:
		SceneSounds.play("step_wood", lerpf(0.9, 0.15, float(i) / (STEPS - 1)))
		await get_tree().create_timer(STEP_TIME * 1.1 * hurry).timeout
	_mark("study_steps")
	_refresh()
	SceneSounds.play("page", 0.5)
	await _say(BEATS.gone)
	_busy = false


func _fall_in(to: float, seconds: float) -> void:
	create_tween().tween_method(_set_shadow, _shadow, to, seconds * hurry)


func _set_shadow(value: float) -> void:
	_shadow = value
	_marks.queue_redraw()


func _draw_marks() -> void:
	for pin in PINS:
		_marks.draw_circle(pin + Vector2(2, 3), 4.5, Color(0.1, 0.06, 0.03, 0.45))
		_marks.draw_circle(pin, 4.5, Color("#9c2b20"))
		_marks.draw_circle(pin + Vector2(-1.3, -1.5), 1.5, Color("#f0a890"))
	if _shadow > 0.0:
		_marks.draw_texture_rect_region(MAN, Rect2(SHADOW_FEET - Vector2(SHADOW_SIZE.x / 2.0, SHADOW_SIZE.y), SHADOW_SIZE), MAN_FRONT, Color(0, 0, 0, 0.62 * _shadow))
	if note_lies_there():
		_marks.draw_set_transform(NOTE.pos + Vector2(0, 18), -0.22)
		_marks.draw_rect(Rect2(-15, -9, 32, 21), Color(0.08, 0.04, 0.02, 0.45))
		_marks.draw_rect(Rect2(-17, -11, 32, 21), Color("#f1e3c0"))
		_marks.draw_line(Vector2(-1, -11), Vector2(-1, 10), Color("#cbb78c"), 1.2)
		for y in [-5, 0]:
			_marks.draw_line(Vector2(-13, y), Vector2(10, y), Color("#6a4a30"), 1.1)
		_marks.draw_set_transform(Vector2.ZERO)


## Speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _say(parts: Array) -> void:
	scripted = true
	scene_dialogue.conversation(parts)
	for part in parts:
		await scene_dialogue.say(part[0], part.slice(1))
	scripted = false
