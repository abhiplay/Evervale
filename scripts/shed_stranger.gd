extends Node
## The Forgotten Shed (EV-MQ-003), the part with people in it (no class_name; load it by path). exterior_home.gd adds one to the scenes it is about.
##   Community Garden: as Oliver comes to put the can back, a hooded woman stands over the photograph on the workbench. She sees him and
##     runs up the north path, and it gets dark (shed_woman_seen; evening.gd brings the night everywhere while is_night()).
##   The house: Amelia has waited up (amelia_at_home.gd, "waiting"). He tells her (shed_woman_told), and they decide to go and look together.
##   The bedroom: he sleeps, and Amelia's good morning sends them both to the garden (shed_night_over, bedroom_upstairs.gd).
##   Community Garden: Amelia is with him (amelia_companion.gd), and the things on the workbench can be looked at (community_garden.gd).

const MISSION := "EV-MQ-003"
const SEEN := "shed_woman_seen"
const TOLD := "shed_woman_told"
const SLEPT := "shed_night_over"
const SCENES := ["community_garden", "home_floor1"]

const HER_SHEETS := "res://data/hooded_woman_animations.json"
const HER_SIZE := PlayerCharacter.SIZE * 1.04
## Where she stands at the workbench, and the way she runs: round the top of the mud to the path, and out of the picture.
const AT_BENCH := Vector2(1029, 346)
const WAY := [Vector2(930, 322), Vector2(800, 205), Vector2(812, 110), Vector2(880, -30)]
const RUN := 280.0
const RUN_PACE := 1.7
## How far up the path he comes before she hears him.
const HE_STOPS := Vector2(775, 620)
const HIS_PACE := 95.0
## The view on her, and how much closer it comes.
const VIEW := Vector2(960, 330)
const CLOSER := 1.35
const SOUND := "res://assets/audio/suspense.wav"
## She turns when the strings break out: TURN seconds into the sound (tools/compose_suspense.mjs has the same number).
const TURN := 6.0
const FREEZES := 1.15
## How long the scene's own music stays quiet.
const MUSIC_WAITS := 13.0
const FADE := 0.7
## What stands between the trees for a moment after she has gone. Only Oliver sees it (forest_spirit.gd).
const Spirit = preload("res://scripts/forest_spirit.gd")
const SPIRIT_AT := Vector2(968, 166)
const SPIRIT_FAR := 0.62 # the size of it, so far back

const AFTER := [
	{"text": "Hey! Wait! Please!", "emotion": "surprised", "voice": "oliver_wait"},
	{"text": "Gone. A woman in a hood, and she runs like somebody who knows every stone of that path.", "emotion": "surprised", "voice": "oliver_gone"},
	{"text": "She was standing over something on the workbench. A photograph.", "emotion": "thinking"},
	{"text": "And something stood in the trees behind her. Very tall. I looked again, and there was nothing there.", "emotion": "worried"},
	{"text": "And now it's getting dark. I'll put the can back and go home. Amelia has to hear about this.", "emotion": "thinking"}]
const TALK := [
	["Amelia", {"text": "There you are. I was starting to worry. Oliver, what is it? You're as white as a sheet.", "emotion": "surprised", "voice": "amelia_there_you_are"}],
	["Oliver", {"text": "There was somebody at the shed. A woman in a hood, standing over the workbench.", "emotion": "thinking", "voice": "oliver_at_the_shed"},
		{"text": "She was looking at an old photograph. Then she saw me, and she ran. She was gone before I could say a word.", "emotion": "surprised", "voice": "oliver_she_ran"}],
	["Amelia", {"text": "In the community garden? Did you see her face?", "emotion": "surprised"}],
	["Oliver", {"text": "No. But remember the footprints I found there, and that torn strip of cloth? I think they are hers.", "emotion": "thinking"}],
	["Amelia", {"text": "What would anybody want with an old photograph in a garden shed?", "emotion": "thinking"},
		{"text": "We'll go and look tomorrow, the two of us, in daylight. Come to bed now. I'm going up.", "emotion": "smile", "voice": "amelia_tomorrow"}]]
const MORNING := [
	["Amelia", {"text": "Good morning. I hardly slept. I kept thinking about your woman in the hood.", "emotion": "thinking"},
		{"text": "I want to see that photograph. I'll go on ahead and meet you at the Community Garden.", "emotion": "smile"}],
	["Oliver", {"text": "Wait for me at the gate. We'll look through that shed together.", "emotion": "neutral"}]]
const NOT_YET := [{"text": "I can't sleep on this. Amelia is still up downstairs. I have to tell her what I saw.", "emotion": "thinking"}]

var _host: Node2D
var _busy := false
var _settle := 0.6
## The woman while she is here, for the tests and the pictures.
var woman: CharacterSprite


func _init(host: Node2D = null) -> void:
	_host = host
	name = "ShedStranger"


static func _flag(key: String) -> bool:
	return SaveSystem.state.world_state.get(key, false) == true


static func is_on() -> bool:
	return MissionTracker.active_mission() == MISSION


## She is at the workbench when he comes in.
static func is_due() -> bool:
	return is_on() and not _flag(SEEN) and not _flag(SLEPT)


## From her running away until he has slept.
static func is_night() -> bool:
	return is_on() and _flag(SEEN) and not _flag(SLEPT)


## Amelia has not heard of it yet.
static func tell_due() -> bool:
	return is_night() and not _flag(TOLD)


## The day after: the two of them look through the things in the shed.
static func together() -> bool:
	return is_on() and _flag(SLEPT)


func _ready() -> void:
	if _host.SCENE_ID == "community_garden" and is_due():
		woman = CharacterSprite.new()
		woman.name = "HoodedWoman"
		woman.animations_path = HER_SHEETS
		woman.character_scale = _host.PLAYER_SCALE * HER_SIZE
		woman.position = AT_BENCH
		_host.add_figure(woman)
		woman.face(Vector2.UP)


func _process(delta: float) -> void:
	if woman == null or _busy or _host.scripted or _host.transitioning or _host.scene_dialogue.is_open or HudEvents.screen_open:
		return
	_settle -= delta
	if _settle <= 0.0 and is_due():
		_meet()


func _meet() -> void:
	_busy = true
	_host.scripted = true
	_host.click_walker.cancel()
	_host.sprite.update_movement(Vector2.ZERO)
	Music.hush(MUSIC_WAITS)
	var sound := AudioStreamPlayer.new()
	sound.name = "Suspense"
	sound.stream = load(SOUND)
	sound.bus = &"Sound"
	add_child(sound)
	sound.play()
	# The view leaves him and finds her.
	var view := Camera2D.new()
	view.zoom = _host.camera.zoom
	view.position = _host.camera.get_screen_center_position()
	for side in [[SIDE_LEFT, 0.0], [SIDE_TOP, 0.0], [SIDE_RIGHT, _host.IMAGE_SIZE.x], [SIDE_BOTTOM, _host.IMAGE_SIZE.y]]:
		view.set_limit(side[0], int(side[1]))
	_host.add_child(view)
	view.make_current()
	var closer := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	closer.tween_property(view, "position", VIEW, TURN * 0.7)
	closer.tween_property(view, "zoom", _host.camera.zoom * CLOSER, TURN * 0.9)
	if _host.player.position.y > HE_STOPS.y:
		_go(_host.player, _host.sprite, [HE_STOPS], HIS_PACE)
	await get_tree().create_timer(TURN).timeout
	# She hears him.
	woman.face(Vector2(-1, 1))
	_host.sprite.face(AT_BENCH - _host.player.position)
	await get_tree().create_timer(FREEZES).timeout
	woman.speed_scale = RUN_PACE
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(view, "position", Vector2(850, 200), 1.3)
	await _go(woman, woman, WAY, RUN)
	woman.queue_free()
	woman = null
	SaveSystem.state.world_state[SEEN] = true # and with it the night comes (evening.gd)
	SaveSystem.save_game()
	var spirit := Spirit.new(_host, SPIRIT_AT, Spirit.STANDING, Spirit.FAR_OFF, SPIRIT_FAR)
	_host.add_figure(spirit)
	await get_tree().create_timer(1.5).timeout # the light goes first
	await spirit.come(0.5)
	await get_tree().create_timer(1.0).timeout
	await spirit.go(0.9)
	spirit.queue_free()
	var back := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(view, "position", _host.camera.get_screen_center_position(), 1.2)
	back.tween_property(view, "zoom", _host.camera.zoom, 1.2)
	await back.finished
	_host.camera.make_current()
	view.queue_free()
	_host.scene_dialogue.story_moment()
	await _host.scene_dialogue.say(PlayerCharacter.NAME, AFTER)
	MissionTracker.update()
	_host.scripted = false
	_busy = false


## Moves somebody along a way at one speed, turned the way they go.
func _go(node: Node2D, sprite: CharacterSprite, way: Array, speed: float) -> void:
	for spot: Vector2 in way:
		sprite.update_movement(node.position.direction_to(spot))
		await create_tween().tween_property(node, "position", spot, node.position.distance_to(spot) / speed).finished
	sprite.update_movement(Vector2.ZERO)


## He tells Amelia, who has waited up; then she goes upstairs.
func tell() -> void:
	if _busy or not tell_due():
		return
	_busy = true
	_host.scripted = true
	_host.click_walker.cancel()
	_host.scene_dialogue.conversation(TALK)
	for part in TALK:
		await _host.scene_dialogue.say(part[0], part.slice(1))
	await create_tween().tween_property(_host.fade, "modulate:a", 1.0, FADE).finished
	_host.scene_dialogue.end_conversation()
	SaveSystem.state.world_state[TOLD] = true
	SaveSystem.save_game()
	_host.get_node("AmeliaCompanion").leave_him()
	MissionTracker.update()
	await get_tree().create_timer(0.5).timeout
	await create_tween().tween_property(_host.fade, "modulate:a", 0.0, FADE).finished
	_host.scripted = false
	_busy = false
