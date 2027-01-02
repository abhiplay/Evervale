extends Node2D
## Professor Silas Wren (no class_name; load it by path). exterior_home.gd adds one to the scenes in SCENES.
##
## What he says at the College stands in data/people.json, like everybody's words. Here is the rest of him:
##   College: after Oliver has shown him the photograph (silas_confronted) the player chooses whether to show him the notebook as well.
##     The choice is kept in story_choices.silas_notebook ("shown" or "hidden") and as the flag silas_notebook_shown; it changes what he and
##     Amelia say later, never what can be done. Until his last letter is found (EV-CL-008) he is not in the courtyard, but somebody
##     stands at the window upstairs, right of the door, and steps back when Oliver comes up to the door. The door is open a crack then:
##     the way up to his study (silas_study.gd). They see that once (HINT).
##   W12: while the bridge is broken he stands on the far bank, sees them, and walks away into the trees (once, river_silas_seen).
## His part on lantern evening is in lantern_evening.gd. The story he belongs to: docs/STORY_CANON.md.

const SCENES := ["college", "woodland_W12"]
const SPRITE := "res://assets/characters/npcs/silas_wren"
const CHOICE := "silas_notebook"
const SHOWN := "silas_notebook_shown"
const MET := "silas_confronted"
const SEEN := "river_silas_seen"
const HINT := "study_door_seen"
const NOTICE_DOOR := "The College door is open a crack"

const QUESTION := "He is holding out his hand for the notebook."
const ANSWERS := [["shown", "Show him the notebook"], ["hidden", "Say nothing about it"]]
## What is said, by beat: a list of [speaker, line, line, ..].
const BEATS := {
	"shown": [
		["Oliver", {"text": "We have it. We are still reading it.", "emotion": "neutral"}],
		["Silas", {"text": "Then it was there all this time.", "emotion": "sad"},
			{"text": "Keep it. Read it to the last page. And stay away from the old bridge. It isn't safe.", "emotion": "worried"}],
		["Oliver", {"text": "The bridge? I never mentioned a bridge either.", "emotion": "thinking", "tense": "unease"}],
	],
	"hidden": [
		["Oliver", {"text": "A notebook? No. Only the photographs.", "emotion": "neutral"}],
		["Silas", {"text": "Only the photographs. I see.", "emotion": "thinking"},
			{"text": "If it turns up, bring it to me. Not to the elder. To me. And stay away from the old bridge. It isn't safe.", "emotion": "neutral"}],
		["Oliver", {"text": "The bridge? I never mentioned a bridge either.", "emotion": "thinking", "tense": "unease"}],
	],
	"door": [
		["Amelia", {"text": "He's gone in. Oliver, look up. He is standing at that window.", "emotion": "worried", "tense": "unease"}],
		["Oliver", {"text": "And he hasn't shut the door behind him.", "emotion": "thinking"}],
	],
	"far_bank": [["Oliver", "Somebody is standing on the far bank. A brown jacket, round glasses..."]],
	"gone": [
		["Amelia", {"text": "Oliver, that was the professor!", "emotion": "surprised"}],
		["Oliver", {"text": "He saw us. He looked straight at us, and walked away into the trees.", "emotion": "thinking"},
			{"text": "And then something else stood where he had been. Tall, and quite still. Was he running from us, or from that?", "emotion": "worried"}],
	],
	"gone_shown": [["Amelia", {"text": "He told us to stay away from this bridge. So why does he come here himself?", "emotion": "worried"}]],
	"gone_hidden": [["Amelia", {"text": "You told him we had no notebook. I don't think he believed you.", "emotion": "worried"}]],
}

## The glass of the upstairs window right of the door, and its bars, in the picture's own pixels. (The tower window over the door is
## above the edge of the screen from most of the courtyard.)
const GLASS := Rect2(947, 114, 37, 52)
const BARS := Color("#8f4d17")
## His head and one shoulder in the standing picture that looks at us, and where they are in the window: half behind its right side.
const BUST := Rect2(112, 12, 49, 64)
const AT_WINDOW := Rect2(959.5, 134, 24.5, 32)
## He steps back while Oliver is this near the door, and comes forward again once he is this far away.
const DOOR := Vector2(810, 394)
const NEAR := 150.0
const FAR := 240.0

## Where he stands on each bank of the river, and how far he walks off.
const BANKS := {"east": Vector2(1290, 446), "west": Vector2(330, 408)}
const MIDDLE := 835.0
const SIGHT := 960.0
const WALKS_OFF := 250.0
const WALK_SECONDS := 3.2

var scene
var figure: NpcSprite
var at_window := 0.0
var _there := true
var _bust: Texture2D
var _wait := 0.8
var _busy := false
var _stepped_back := false


func _init(owner_scene = null) -> void:
	scene = owner_scene
	name = "Silas"
	z_index = -9


func _ready() -> void:
	if scene == null:
		scene = get_parent()
	_bust = load(SPRITE + "_stand.png")
	if scene.SCENE_ID == "woodland_W12" and _comes_to_the_river():
		_stand_on_the_far_bank()
	queue_redraw()


## Every line and answer the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [QUESTION, ANSWERS, BEATS, NOTICE_DOOR]


static func _flag(key: String) -> bool:
	return SaveSystem.state.world_state.get(key, false) == true


## The photograph has been shown to him and the question about the notebook is still open.
static func asks() -> bool:
	return _flag(MET) and not SaveSystem.state.story_choices.has(CHOICE) and int(SaveSystem.state.inventory.get("silas_notebook", 0)) > 0


## He keeps out of their way, from the photograph until his last letter is found.
static func hides() -> bool:
	return _flag(MET) and not SaveSystem.state.collected_clues.has("EV-CL-008")


static func _comes_to_the_river() -> bool:
	return _flag(MET) and not _flag(SEEN) and load("res://scripts/river_crossing.gd").is_broken()


func _free() -> bool:
	return not (_busy or scene.scripted or scene.transitioning or scene.scene_dialogue.is_open or HudEvents.screen_open)


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)
	if scene.SCENE_ID == "college":
		if asks() and _free():
			_ask()
		elif hides() and not _flag(HINT) and _wait <= 0.0 and _free() and scene.find_child("Person_silas_wren", true, false) == null:
			_see_the_door()
		# What Silas Hid can end here, when the cabin's part of it was done first.
		load("res://scripts/hale_cabin_interior.gd").reward_hid()
		_watch(delta)
	elif figure != null and _wait <= 0.0 and _free() and scene.player.position.distance_to(figure.position) < SIGHT:
		_see_him()


# ---------------------------------------------------------------- the notebook

func _ask() -> void:
	_busy = true
	scene.scripted = true
	var box = load("res://scripts/ui/choice_box.gd").new(QUESTION, ANSWERS)
	scene.scene_dialogue.get_parent().add_child(box)
	choose(await box.chosen)


## The choice is saved before the answer is spoken.
func choose(id: String) -> void:
	_busy = true
	SaveSystem.state.story_choices[CHOICE] = id
	SaveSystem.state.world_state[SHOWN] = id == "shown"
	SaveSystem.save_game()
	await _say(BEATS[id])
	_busy = false


func _see_the_door() -> void:
	SaveSystem.state.world_state[HINT] = true
	SaveSystem.save_game()
	await _say(BEATS.door)
	HudEvents.notification_requested.emit(NOTICE_DOOR)


# ---------------------------------------------------------------- the window

func _watch(delta: float) -> void:
	var away: float = scene.player.position.distance_to(DOOR)
	if away < NEAR:
		if _there and at_window > 0.5 and not _stepped_back:
			_stepped_back = true # once a visit
			Music.tense("unease")
		_there = false
	elif away > FAR:
		_there = true
	var wanted := 1.0 if _there and hides() and scene.find_child("Person_silas_wren", true, false) == null else 0.0
	if at_window != wanted:
		at_window = move_toward(at_window, wanted, delta * 1.6)
		queue_redraw()


func _draw() -> void:
	if at_window <= 0.0:
		return
	draw_texture_rect_region(_bust, AT_WINDOW, BUST, Color(0.26, 0.13, 0.07, 0.94 * at_window))
	draw_line(Vector2(GLASS.get_center().x, GLASS.position.y), Vector2(GLASS.get_center().x, GLASS.end.y), BARS, 4.5)
	draw_line(Vector2(GLASS.position.x, 132.8), Vector2(GLASS.end.x, 132.8), BARS, 4.0)
	draw_line(Vector2(GLASS.position.x, 151.3), Vector2(GLASS.end.x, 151.3), BARS, 2.0)


# ---------------------------------------------------------------- the far bank

func _stand_on_the_far_bank() -> void:
	figure = NpcSprite.new()
	figure.sheet_base = SPRITE
	figure.figure_height = scene.PLAYER_SCALE * PlayerCharacter.HEIGHT
	figure.name = "SilasFarBank"
	figure.position = BANKS["east" if scene.player.position.x < MIDDLE else "west"]
	scene.add_figure(figure)


## The view goes over to him, he turns and walks off between the trees, and it comes back to Oliver.
func _see_him() -> void:
	_busy = true
	scene.scripted = true
	SaveSystem.state.world_state[SEEN] = true
	SaveSystem.save_game()
	Music.tense("dread")
	var eye := Node2D.new()
	eye.position = scene.player.position
	add_child(eye)
	scene.camera.follow = eye
	var over := create_tween().set_trans(Tween.TRANS_SINE)
	over.tween_property(eye, "position", figure.position, 1.1)
	await over.finished
	await scene.scene_dialogue.say(BEATS.far_bank[0][0], BEATS.far_bank[0].slice(1))
	var way := Vector2.RIGHT if figure.position.x > MIDDLE else Vector2.LEFT
	figure.walk(way)
	var off := create_tween()
	off.tween_property(figure, "position", figure.position + way * WALKS_OFF, WALK_SECONDS)
	off.parallel().tween_property(figure, "modulate:a", 0.0, 0.7).set_delay(WALK_SECONDS - 0.7)
	await off.finished
	# Where he stood, something else stands for a moment (forest_spirit.gd).
	var spirit = load("res://scripts/forest_spirit.gd").new(scene, figure.position - way * WALKS_OFF + Vector2(0, -36))
	figure.queue_free()
	figure = null
	scene.add_figure(spirit)
	await get_tree().create_timer(0.4).timeout
	Music.tense("shock")
	await spirit.come()
	await get_tree().create_timer(1.1).timeout
	await spirit.go()
	spirit.queue_free()
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(eye, "position", scene.player.position, 0.9)
	await back.finished
	scene.camera.follow = scene.player
	eye.queue_free()
	await _say(BEATS.gone + BEATS["gone_shown" if _flag(SHOWN) else "gone_hidden"])
	_busy = false


## Speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _say(parts: Array) -> void:
	scene.scripted = true
	scene.scene_dialogue.conversation(parts)
	for part in parts:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false
