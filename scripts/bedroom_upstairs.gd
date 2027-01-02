class_name BedroomUpstairs
extends "res://scripts/exterior_home.gd"
## The upstairs bedroom, reached by the stairs from the ground floor. The stairs down are at the
## bottom left of the room, through the opening in the floor. Until Amelia and Oliver have settled in (their
## "Our New Home" talk, CS-003), the room is still empty: its furniture is taken out and only the walls stay.
## (The radio that used to move up here and the bed that started the night of 2:17 were retired; see
## docs/DESIGN_DELTA.md.)

## The empty room's picture, for the look around. The room's collision comes from its walk masks (WalkMask): the
## empty room's walls, or the furnished room's walls and furniture.
const EMPTY_PICTURE := "res://assets/environments/bedroom_upstairs_empty.webp"
const EMPTY_MASK := "res://data/walkmasks/bedroom_upstairs_empty.png"
const FURNISHED_MASK := "res://data/walkmasks/bedroom_upstairs_furnished.png"
## The bed, in the furnished room (where the player stands to use it), and how long the night's fades and pause last.
const BED_POSITION := Vector2(720, 790)
const FADE_SECONDS := 0.8
const NIGHT_SECONDS := 1.0
## The bed with the two of them asleep, over the room's own (tools/cut_home_poses.gd), and how long it is seen.
const ASLEEP := "res://assets/environments/bedroom_asleep.png"
const ASLEEP_AT := Vector2(553, 296)
const ASLEEP_SECONDS := 2.4
## The multiply overlays of the night and the morning, and how long they take.
const NIGHT_OVERLAY := "res://assets/ui/overlay_night.png"
const MORNING_OVERLAY := "res://assets/ui/overlay_morning.png"
const NIGHT_TINT_SECONDS := 0.6
const MORNING_FADE_SECONDS := 1.5
## After a night ends the bed ignores interact for this long, so mashing E through the morning line cannot sleep again.
const BED_COOLDOWN_SECONDS := 1.0
var _bed_ready_at := 0

const FirstEvening := preload("res://scripts/first_evening.gd")
const ShedStranger := preload("res://scripts/shed_stranger.gd")


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/bedroom_upstairs.webp"
	COLLISION_DATA = "res://data/bedroom_upstairs_collision.json"
	IMAGE_SIZE = Vector2(1448, 1086)
	SPAWN_DEFAULT = Vector2(300, 780)
	SPAWNS = {
		"from_stairs": Vector2(300, 780),
	}
	GATE_RECT = Rect2(0, 0, 0, 0)
	EXITS = [
		{"rect": Rect2(215, 930, 135, 110), "scene": "res://scenes/HomeFloor1.tscn", "spawn": "from_bedroom"},
	]
	# The rooms are drawn large, so the character is drawn larger here to match them.
	PLAYER_SCALE = PlayerCharacter.WHOLE_PICTURE
	OCCLUDERS = [
		Rect2(560, 290, 320, 460), Rect2(465, 330, 105, 110), Rect2(870, 330, 105, 110),
		Rect2(1150, 355, 115, 560), Rect2(190, 200, 100, 470), Rect2(290, 515, 65, 95),
		Rect2(1120, 180, 135, 155), Rect2(520, 880, 405, 55),
	]
	HAS_DOOR = false
	MAP_PLACE = "home"
	SCENE_ID = "bedroom_upstairs"


func _ready() -> void:
	super()
	if not SaveSystem.state.cutscenes_viewed.has(HomePets.CUTSCENE):
		_empty_the_room()
	else:
		WalkMask.apply(self, FURNISHED_MASK)
		# The bed, once the house is settled: Sleep starts a new day (and the first night's save).
		interactables.append({"id": "bed", "pos": BED_POSITION, "label": "Sleep", "action": "sleep"})
	# The look around the house, once Evelyn has left.
	add_child(HouseInspection.new(self))


## Sleep: fade out, the day goes up by one, the game is saved, then fade back in to Amelia's morning words. It never
## changes any mission state itself; MissionTracker simply re-reads the new day. Input is blocked while it plays.
func _do_action(action: String) -> void:
	if action == "sleep" and not scripted and not transitioning and not scene_dialogue.is_open \
			and Time.get_ticks_msec() >= _bed_ready_at:
		if FirstEvening.is_cooking():
			scene_dialogue.say(PlayerCharacter.NAME, [{"text": "Something smells good downstairs. Supper first, then bed.", "emotion": "smile"}])
			return
		if ShedStranger.tell_due():
			scene_dialogue.say(PlayerCharacter.NAME, ShedStranger.NOT_YET)
			return
		sleep()


func sleep() -> void:
	scripted = true
	click_walker.cancel()
	# The night tint (multiply) comes over the room first, then the black; the morning light replaces it as the black goes.
	var night := _overlay(NIGHT_OVERLAY)
	var morning := _overlay(MORNING_OVERLAY)
	var dim := create_tween()
	dim.tween_property(night, "modulate:a", 1.0, NIGHT_TINT_SECONDS)
	await dim.finished
	var out := create_tween()
	out.tween_property(fade, "modulate:a", 1.0, FADE_SECONDS)
	await out.finished
	await _show_asleep()
	SaveSystem.state.day = int(SaveSystem.state.day) + 1
	SaveSystem.save_game()
	SceneSounds.morning() # the birds are up before the light is
	await get_tree().create_timer(NIGHT_SECONDS).timeout
	MissionTracker.update()
	var back := create_tween().set_parallel(true)
	back.tween_property(fade, "modulate:a", 0.0, FADE_SECONDS)
	back.tween_property(night, "modulate:a", 0.0, FADE_SECONDS)
	back.tween_property(morning, "modulate:a", 1.0, FADE_SECONDS)
	await back.finished
	var glow := create_tween()
	glow.tween_property(morning, "modulate:a", 0.0, MORNING_FADE_SECONDS)
	glow.finished.connect(func():
		for rect in [night, morning]:
			if is_instance_valid(rect):
				rect.queue_free()
	)
	await _morning()
	# The press that closed the morning line, and any quick repeats, must not start another night.
	_bed_ready_at = Time.get_ticks_msec() + int(BED_COOLDOWN_SECONDS * 1000.0)
	scripted = false


## The two of them asleep, seen for a moment in the dark room between two fades. Ends on black, with everyone back where they were.
func _show_asleep() -> void:
	var evening := get_node("Evening")
	evening.force(true)
	var bed := Sprite2D.new()
	bed.texture = load(ASLEEP)
	bed.centered = false
	bed.position = ASLEEP_AT
	bed.z_index = 30 # over everything in the room but the lamps' light
	add_child(bed)
	var hidden := [player, get_node("AmeliaAtHome").figure, get_node("AmeliaCompanion").figure].filter(func(who): return who.visible)
	for who in hidden:
		who.modulate.a = 0.0
	await create_tween().tween_property(fade, "modulate:a", 0.0, FADE_SECONDS).finished
	await get_tree().create_timer(ASLEEP_SECONDS).timeout
	await create_tween().tween_property(fade, "modulate:a", 1.0, FADE_SECONDS).finished
	bed.queue_free()
	for who in hidden:
		who.modulate.a = 1.0
	evening.force(false)


## A full-screen picture drawn with a multiply blend (white leaves the room as it is, the coloured edges tint it), just
## under the black fade so the fade covers it. It starts invisible and never takes the mouse.
func _overlay(path: String) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = load(path)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	rect.material = material
	rect.modulate.a = 0.0
	fade.get_parent().add_child(rect)
	fade.get_parent().move_child(rect, fade.get_index())
	return rect


## Amelia's morning. The garden request is made once: when A Garden of Our Own is on, the plot is watered and she has
## not asked yet. The flag is written before the words, so the request cannot repeat. Anything else is a plain good morning.
func _morning() -> void:
	var world: Dictionary = SaveSystem.state.world_state
	if FirstEvening.is_on():
		world[FirstEvening.SLEPT] = true
		SaveSystem.save_game()
		await scene_dialogue.say("Amelia", [
			{"text": "Good morning, Oliver! Listen to those birds. I slept like a stone.", "emotion": "happy"},
			{"text": "You said Henry is keeping a seat for you at his café. Go and have that coffee.", "emotion": "smile"},
			{"text": "And come home afterwards. I have an idea for the front garden, and I want to show you.", "emotion": "happy"},
		])
		await scene_dialogue.say("Oliver", [{"text": "Now I'm curious. I won't be long.", "emotion": "smile"}])
		MissionTracker.update()
	elif ShedStranger.is_night():
		world[ShedStranger.SLEPT] = true
		SaveSystem.save_game()
		scene_dialogue.conversation(ShedStranger.MORNING)
		for part in ShedStranger.MORNING:
			await scene_dialogue.say(part[0], part.slice(1))
		MissionTracker.update()
	elif MissionTracker.active_mission() == "EV-MQ-002" and world.get("garden_plot_watered", false) == true \
			and not world.get("garden_quest_given", false):
		world["garden_quest_given"] = true
		SaveSystem.save_game()
		await scene_dialogue.say("Amelia", [
			{"text": "Good morning, Oliver! I've been thinking about the front garden since you watered the plot.", "emotion": "happy"},
			{"text": "I'd love it to feel like ours. Could you find three kinds of wildflowers, and the old watering can?", "emotion": "smile"},
			{"text": "There might be someone in town who knows where to find these.", "emotion": "thinking"},
		])
		await scene_dialogue.say("Oliver", [{"text": "Wildflowers and a watering can. I'll ask around.", "emotion": "smile"}])
		MissionTracker.update()
	else:
		await scene_dialogue.say("Amelia", [{"text": "Good morning, Oliver. Did you sleep well?", "emotion": "smile"}])


## Takes the furniture out of the room until they have settled in: the empty picture replaces the furnished one,
## the furniture's solids go, and the walls of the empty room take their place.
func _empty_the_room() -> void:
	var furnished: Texture2D = $Sprite_0.texture
	var empty: Texture2D = load(EMPTY_PICTURE)
	for child in get_children():
		if child is Sprite2D and child.texture == furnished:
			child.texture = empty
	# The furniture's own pieces go too (they are sorted with the player, not children of the room), so no bed is left to walk over.
	for piece in _depth_root.get_children():
		if piece is Sprite2D and piece.texture == furnished:
			_depth_root.remove_child(piece)
			piece.queue_free()
	occluder_sprites = []
	WalkMask.apply(self, EMPTY_MASK)
