extends Node2D
## The old garden at dusk (EV-MQ-011 steps 3 to 7, docs/FULL_GAME_BUILD_PLAN.md section 8). The phase node of the Woodland scene W20,
## attached by the "scripts" key of its data (no class_name; load it by path).
##
## Nothing at all is added before EV-MQ-011 is the active mission (owner decision D23). After that, what is here follows the flags alone
## (phase()), so a save made in the middle of any beat goes on from there. Nothing chases, nothing can fail.
## The light is drawn in code; the hooded woman has her own walk. The dusk is a tint on the
## whole scene ("NightTint", the name DialogueStage looks for, so that the garden is dusky behind the people talking too).

const Puzzle = preload("res://scripts/puzzle.gd")
const Garden = preload("res://scripts/living_garden.gd")

const MISSION := "EV-MQ-011"
const TRUTH := "evflag_090_truth_understood"
const MET := "finale_met"
const TONE_CHOSEN := "finale_tone_chosen"
const VOICES_HEARD := "finale_voices_heard"
const VOICES_PASSED := "finale_voices_passed"
const FLOWERS := "evflag_095_five_flowers"
const PACT := "evflag_094_new_pact"
const RESTORED := "evflag_093_garden_restored"
const PUZZLE_ID := "EV-PZ-007"

const SHE := "The hooded woman"
const VOICE := "A familiar voice"
## Its name once it is seen and still says it is her (its picture: SceneDialogue.PORTRAITS).
const FALSE_ONE := "Amelia?"
const Spirit = preload("res://scripts/forest_spirit.gd")
## On the east path, before the arch. From the voices until the promise it stays there, no nearer, half in the dark.
const SPIRIT_AT := Vector2(1228, 458)
const SPIRIT_SIZE := 1.3 # it is at its tallest here
const SPIRIT_WAITS := 0.7
## She goes and stands between it and Oliver, and back to the beds.
const HER_GUARD := [Vector2(850, 668), Vector2(925, 640), Vector2(1010, 545), Vector2(1052, 466)]

## Where she stands: by the dry fountain, and later beside the beds, with the way between them round the basin.
const BY_FOUNTAIN := Vector2(752, 440)
const BY_BEDS := Vector2(776, 517) # on the ring, clear of Amelia at Oliver's side
const HER_SHEETS := "res://data/hooded_woman_animations.json"
## Next to Oliver (PlayerCharacter.SIZE): a grown woman, a touch taller.
const HER_SIZE := PlayerCharacter.SIZE * 1.04
const HER_WALK_SECONDS := 1.4
const HER_WAY := [Vector2(745, 485), BY_BEDS]
## Oliver comes this near before the voices are heard.
const VOICES_AT := Vector2(876, 565)
const VOICES_REACH := 60.0

## What can be used in each phase: pos is where Oliver stands.
const USES := {
	"meet": {"finale_woman": {"pos": Vector2(694, 430), "label": SHE}},
	"tone": {
		"finale_gentle": {"pos": Vector2(655, 430), "label": "Speak gently"},
		"finale_wary": {"pos": Vector2(535, 430), "label": "Stay wary"},
		"finale_open": {"pos": Vector2(395, 430), "label": "Tell her what we found"},
	},
	"voices": {"finale_path": {"pos": Vector2(900, 625), "label": "Keep to the path"}},
	"beds": {"finale_beds": {"pos": Vector2(905, 668), "label": "Plant the flowers"}},
	"pact": {"finale_promise": {"pos": Vector2(905, 650), "label": "Make the promise"}},
}
## The three ways to speak to her: how it is kept in story_choices, the flag it sets ("" for none) and what Oliver says.
const TONES := {
	"finale_gentle": {"tone": "respectful", "flag": "evflag_091_respectful", "line": "We didn't come to take anything. We came to remember."},
	"finale_wary": {"tone": "guarded", "flag": "evflag_092_guarded", "line": "Stay where you are. Tell us who you are first."},
	"finale_open": {"tone": "open", "flag": "", "line": "We found the notes in the cabin. Silas kept them for you."},
}
## What is said, by beat: a list of [speaker, line, line, ..].
const BEATS := {
	"no_light": [["Amelia", "It will be dark soon. We should bring a light from the cabin."]],
	"meet": [[SHE, {"text": "You should not have come here at dusk. Go back to the village. Please.", "tense": "unease", "voice": "her_go_back"}]],
	"answer": [[SHE, "Then you know what this garden was for."], ["Amelia", "Five beds. The founders kept them together. We can too."]],
	"voices": [[VOICE, {"text": "Oliver? Over here. Leave the flowers, come this way.", "tense": "dread", "voice": "false_over_here"}]],
	"voices_seen": [[FALSE_ONE, {"text": "It's only me. Come, take my hand.", "tense": "dread", "voice": "false_take_my_hand"}], ["Amelia", {"text": "That isn't me. Stay with me.", "emotion": "worried", "voice": "amelia_not_me"}],
		[SHE, {"text": "Not him. You will come no nearer.", "voice": "her_no_nearer"}, "It keeps whatever people forget. It knows her voice, and nothing of why she calls you."]],
	"passed": [["Oliver", "We keep to the path. Together."]],
	"no_plants": [["Amelia", "We need all five plants from Arthur's list for this."]],
	"flowers": [["Amelia", "All five, side by side again."]],
	"pact": [[SHE, {"text": "One keeper was never meant to carry it alone.", "voice": "her_one_keeper"}], ["Amelia", "Then it won't be one. It'll be all of us."]],
	"gone": [["Amelia", "It's gone."], [SHE, {"text": "Not gone. Quiet. It will stay quiet for as long as you remember.", "voice": "her_remember"}]],
}
## The notice frame holds about 34 letters (NotificationSystem).
const NOTICE_SQUARE := "The village gathers in the square"

## The five beds in a row on the grass east of the south path, each with the plant that belongs in it.
const BEDS := [["Belonging", "plant_hearthroot"], ["Love", "plant_twinheart"], ["Sacrifice", "plant_emberveil"], ["Truth", "plant_clearwort"], ["Promise", "plant_lanternlily"]]
const BED_FIRST := Vector2(980, 668)
const BED_STEP := 66.0
const BED_ART := preload("res://assets/environments/woodland/props/garden_bed.png")
const BED_WIDE := 65.0

const DUSK := Color(0.66, 0.6, 0.84)
const RING := Color(0.95, 0.88, 0.65, 0.55)
const WORDS := Color(1.5, 1.45, 1.1)

var scene
## The figure, the dusk, the light round Oliver and the words over it; all null until the garden is dusky.
var woman: CharacterSprite
var spirit: Sprite2D
var dusk: CanvasModulate
var _glow: Sprite2D
var _words: Node2D
var _timer := 0.0
var _drawn := ""
var _light_line_said := false
## A beat of its own is moving the spirit and the woman.
var _staged := false


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	_tick()


## Every line, label, name and notice the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [SHE, VOICE, FALSE_ONE, USES, TONES, BEATS, NOTICE_SQUARE, BEDS]


# ---------------------------------------------------------------- the story so far

func _flag(key: String) -> bool:
	return SaveSystem.state.world_state.get(key, false) == true


## Where the evening is, from the flags alone.
func phase() -> String:
	if MissionTracker.active_mission() != MISSION or _flag("ending_seen"):
		return "off"
	if not _flag(TRUTH) or not Garden.has_item("lantern"):
		return "no_light"
	if not _flag(MET):
		return "meet"
	if not _flag(TONE_CHOSEN):
		return "tone"
	if not _flag(VOICES_PASSED):
		return "voices"
	if not _flag(FLOWERS):
		return "beds"
	return "done" if _flag(PACT) else "pact"


## True when nothing is on: no talk, no screen, no beat, no change of scene.
func _free() -> bool:
	return not (scene.scripted or scene.transitioning or scene.scene_dialogue.is_open or HudEvents.screen_open)


func _note_cutscene(id: String) -> void:
	if not SaveSystem.state.cutscenes_viewed.has(id):
		SaveSystem.state.cutscenes_viewed.append(id)


## Writes flags and what goes with them to the save as one, and moves the mission on.
func _mark(flags: Array) -> void:
	for flag in flags:
		SaveSystem.state.world_state[flag] = true
	SaveSystem.save_game()
	MissionTracker.update()


# ---------------------------------------------------------------- frame

func _process(_delta: float) -> void:
	if dusk == null:
		return
	_glow.position = scene.player.position + Vector2(18, -34)
	_words.visible = not scene.scene_dialogue.is_open


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.15:
		_timer = 0.0
		_tick()


func _tick() -> void:
	# The puzzle screen records a solve by itself; the story follows it here, once the screen is closed.
	if phase() == "beds" and Puzzle.solved(PUZZLE_ID) and _free():
		_mark([FLOWERS])
		_say(BEATS.flowers)
	if _flag(PACT) and not _flag(RESTORED):
		_mark([RESTORED])
	var now := phase()
	if now == "no_light" and not _light_line_said and _free():
		_light_line_said = true
		_say(BEATS.no_light)
	if now == "voices" and not _flag(VOICES_HEARD) and _free() and scene.player.position.distance_to(VOICES_AT) <= VOICES_REACH:
		_hear_voices()
	_place_uses(now)
	_set_evening(now)
	_keep_spirit(now)
	var look := "%s %s" % [now, _flag(FLOWERS)]
	if look != _drawn:
		_drawn = look
		queue_redraw()
		if _words != null:
			_words.queue_redraw()


## The scene rebuilds its list of interactables, so everything is looked up by id each time.
func _place_uses(now: String) -> void:
	for in_phase in USES:
		for id in USES[in_phase]:
			var item: Dictionary = scene._item_by_id(id)
			if in_phase != now:
				scene.interactables.erase(item)
			elif item.is_empty():
				scene.interactables.append({"id": id, "pos": USES[in_phase][id].pos, "label": USES[in_phase][id].label, "action": "finale:" + id})


## Brings the dusk, the light and the hooded woman, or takes them away.
func _set_evening(now: String) -> void:
	var evening := now != "off" and now != "no_light"
	if evening and dusk == null:
		_make_evening()
		var waits: bool = now in ["meet", "tone"]
		woman.position = BY_FOUNTAIN if waits else BY_BEDS
		# Oliver talks to her from the left at the fountain, and from the right at the beds.
		woman.face(Vector2.LEFT if waits else Vector2.RIGHT)
	elif not evening and dusk != null:
		for node in [woman, dusk, _glow, _words]:
			node.queue_free()
		woman = null
		dusk = null
		_glow = null
		_words = null


func _make_evening() -> void:
	woman = CharacterSprite.new()
	woman.animations_path = HER_SHEETS
	woman.character_scale = scene.PLAYER_SCALE * HER_SIZE
	scene.add_figure(woman)
	# It tints the scene only: the prompts, the talk and the HUD are on layers of their own.
	dusk = CanvasModulate.new()
	dusk.name = "NightTint"
	dusk.color = DUSK
	scene.add_child(dusk)
	_glow = Sprite2D.new()
	_glow.texture = _light()
	# Made up for the dusk, which dims it too.
	_glow.modulate = Color(1.7, 1.8, 1.3)
	_glow.z_as_relative = false
	_glow.z_index = 41
	_glow.material = CanvasItemMaterial.new()
	_glow.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(_glow)
	_words = Node2D.new()
	_words.z_as_relative = false
	_words.z_index = 42
	add_child(_words)
	_words.draw.connect(_draw_words)
	_process(0.0)


func _light() -> GradientTexture2D:
	var light := GradientTexture2D.new()
	light.gradient = Gradient.new()
	light.gradient.offsets = PackedFloat32Array([0.0, 0.06, 0.35, 1.0])
	light.gradient.colors = PackedColorArray([Color(1.0, 0.85, 0.5, 0.85), Color(0.9, 0.62, 0.28, 0.4), Color(0.6, 0.38, 0.14, 0.18), Color(0.4, 0.2, 0.05, 0.0)])
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 340
	light.height = 340
	return light


# ---------------------------------------------------------------- what is done

## Returns what happened, or "" for an action that is not this node's.
func act(action: String) -> String:
	if not action.begins_with("finale:"):
		return ""
	var id := action.trim_prefix("finale:")
	var now := phase()
	if not USES.get(now, {}).has(id):
		return "nothing"
	match now:
		"meet":
			_note_cutscene("CS-013")
			_mark([MET])
			_say(BEATS.meet)
		"tone":
			_choose(id)
		"voices":
			var heard := _flag(VOICES_HEARD)
			_note_cutscene("CS-014")
			_mark([VOICES_HEARD, VOICES_PASSED])
			if heard:
				_say(BEATS.passed)
			else:
				_show_voices(BEATS.passed)
		"beds":
			if not Garden.missing().is_empty():
				_say(BEATS.no_plants)
				return "no_plants"
			HudEvents.puzzle_requested.emit(PUZZLE_ID)
		"pact":
			_note_cutscene("CS-015")
			_mark([PACT, RESTORED])
			_promise()
	_tick.call_deferred()
	return now


func _choose(id: String) -> void:
	var tone: Dictionary = TONES[id]
	SaveSystem.state.story_choices["finale_tone"] = tone.tone
	_mark([tone.flag, TONE_CHOSEN] if tone.flag != "" else [TONE_CHOSEN])
	await _say([["Oliver", tone.line]] + BEATS.answer)
	# She goes ahead to the beds.
	if woman != null:
		_she_walks(HER_WAY, HER_WALK_SECONDS, Vector2.RIGHT)


func _hear_voices() -> void:
	_note_cutscene("CS-014")
	_mark([VOICES_HEARD])
	_show_voices([])


## The voice first; then they see what has it, and she steps in between.
func _show_voices(after: Array) -> void:
	_staged = true
	await _say(BEATS.voices)
	scene.scripted = true
	_make_spirit(0.0)
	spirit.take_pose(Spirit.REACHING)
	await spirit.look()
	Music.tense("shock")
	await spirit.come()
	await get_tree().create_timer(0.6).timeout
	await _she_walks(HER_GUARD, 2.0, Vector2.RIGHT)
	await get_tree().create_timer(0.5).timeout
	await spirit.look_away()
	await _say(BEATS.voices_seen)
	spirit.take_pose(Spirit.STANDING)
	create_tween().tween_property(spirit, "modulate:a", SPIRIT_WAITS, 1.0)
	_staged = false
	if not after.is_empty():
		await _say(after)
	_she_walks([HER_GUARD[2], HER_GUARD[1], HER_GUARD[0], BY_BEDS], 2.8, Vector2.RIGHT)


## It is there from the voices until the promise, after a reload too.
func _keep_spirit(now: String) -> void:
	if _staged:
		return
	var there := now in ["voices", "beds", "pact"] and _flag(VOICES_HEARD)
	if there and spirit == null:
		_make_spirit(SPIRIT_WAITS)
	elif not there and spirit != null:
		spirit.queue_free()
		spirit = null


func _make_spirit(there: float) -> void:
	spirit = Spirit.new(scene, SPIRIT_AT, Spirit.STANDING, Spirit.NEAR, SPIRIT_SIZE)
	spirit.modulate.a = there
	scene.add_figure(spirit)


## At one steady speed along a way, turned the way she goes, and then to one side.
func _she_walks(way: Array, seconds: float, then: Vector2) -> void:
	var length := 0.0
	var from := woman.position
	for spot: Vector2 in way:
		length += from.distance_to(spot)
		from = spot
	var walk := woman.create_tween()
	from = woman.position
	for spot: Vector2 in way:
		walk.tween_callback(woman.update_movement.bind(from.direction_to(spot)))
		walk.tween_property(woman, "position", spot, seconds * from.distance_to(spot) / length)
		from = spot
	walk.tween_callback(woman.face.bind(then))
	await walk.finished


func _promise() -> void:
	_staged = true
	await _say(BEATS.pact)
	if spirit != null:
		scene.scripted = true
		await spirit.look()
		await get_tree().create_timer(0.5).timeout
		Music.tense("release")
		await spirit.go(2.4)
		await spirit.look_away()
		spirit.queue_free()
		spirit = null
	_staged = false
	await _say(BEATS.gone)
	HudEvents.notification_requested.emit(NOTICE_SQUARE)


## Speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _say(parts: Array) -> void:
	scene.scripted = true
	scene.scene_dialogue.story_moment()
	for part in parts:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false


# ---------------------------------------------------------------- drawing

func _bed(i: int) -> Vector2:
	return BED_FIRST + Vector2(i * BED_STEP, 0)


## The beds are there from the voices on. Once they are planted they stay, after the ending too.
func beds_shown() -> bool:
	return phase() in ["voices", "beds", "pact", "done"] or _flag(FLOWERS)


## On the ground, under the figures: the five beds from the voices on, and a ring where something is to be used.
func _draw() -> void:
	var now := phase()
	if beds_shown():
		for i in BEDS.size():
			var high := BED_WIDE * BED_ART.get_height() / BED_ART.get_width()
			draw_texture_rect(BED_ART, Rect2(_bed(i) - Vector2(BED_WIDE, high) / 2.0, Vector2(BED_WIDE, high)), false)
			if _flag(FLOWERS):
				for x in [-15.0, 15.0, 0.0]:
					Garden.draw_plant(self, BEDS[i][1], _bed(i) + Vector2(x, 4.0 if x != 0.0 else 9.0), 0.75)
	for id in USES.get(now, {}):
		draw_set_transform(USES[now][id].pos, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 40, RING, 2.5, true)
		draw_set_transform(Vector2.ZERO)


## Over everything: her name, the three ways to speak to her, and the names of the beds.
func _draw_words() -> void:
	var now := phase()
	if now == "meet" or now == "tone":
		_word(SHE, BY_FOUNTAIN + Vector2(0, -122), 15)
	if now == "tone":
		for id in USES.tone:
			_word(USES.tone[id].label, USES.tone[id].pos + Vector2(0, 42), 15)
	if now in ["voices", "beds", "pact", "done"]:
		for i in BEDS.size():
			_word(BEDS[i][0], _bed(i) + Vector2(0, 33), 13)


func _word(text: String, middle: Vector2, size: int) -> void:
	var font := ThemeDB.fallback_font
	var at := middle - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0, 0)
	_words.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(0.08, 0.05, 0.1, 0.9))
	_words.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, WORDS)
