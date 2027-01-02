extends Node
## The first evening in Evervale and the morning after (no class_name; load it by path). exterior_home.gd adds one to the scenes it is about.
##   Town Square: once every neighbour of First Steps (M02) is met and the last one has finished talking, it gets dark and Oliver says it is
##     time to go home (flag first_evening; evening.gd brings the night everywhere while is_on()).
##   The house: Amelia is at the stove (amelia_at_home.gd, "cooking"). Talking to her is supper: the two of them at the table (supper_done).
##   The bedroom: he sleeps, and Amelia's good morning ends First Steps (first_night_done, bedroom_upstairs.gd).
##   The front garden: when A Garden of Our Own begins, Amelia comes over and asks him to water the plot (garden_asked).

const MISSION := "M02"
const DUSK := "first_evening"
const SUPPER := "supper_done"
const SLEPT := "first_night_done"
const ASKED := "garden_asked"
const ASK_DATA := "res://data/garden_asked.json"
## The neighbours of First Steps, each a condition of MissionTracker.
const NEIGHBOURS := ["talked_to:henry_collins", "talked_to:rose_west", "flag:met_townsman", "flag:met_townswoman"]
const SCENES := ["town_square", "home_floor1", "exterior_home"]
## How long the dusk falls before he speaks.
const FALLS := 3.2
const NOTICE := "It's late. Time to head home"
const LATE := [
	{"text": "Look at that, it's getting dark already. All that talking took most of the day.", "emotion": "surprised"},
	{"text": "Time to head home. Amelia will be wondering where I am.", "emotion": "smile"}]
## Supper: the table in the furnished room's picture, what is laid on it, and where the two of them sit behind it.
const ART := "res://assets/items/supper/%s.png"
const TABLE := Rect2(655, 208, 140, 104)
const LAID_AT := Vector2(725, 254)
const LAID_SCALE := 0.235
const SEATS := {"Oliver": Vector2(688, 304), "Amelia": Vector2(762, 299)}
const HIS_PLACE := Vector2(725, 420)
## The view comes closer to the table while they eat.
const VIEW_AT := Vector2(725, 262)
const VIEW_CLOSER := 2.3
const POT_AT := Vector2(1097, 889)
const POT_SCALE := 0.24
const FADE := 0.7
const EATING := 4.2
const CLINK := 0.75

var _host: Node2D
var _busy := false
var _settle := 0.8
var _pot: Node2D


func _init(host: Node2D = null) -> void:
	_host = host
	name = "FirstEvening"


static func _world() -> Dictionary:
	return SaveSystem.state.world_state


static func met() -> int:
	return NEIGHBOURS.filter(MissionTracker.condition_met).size()


## From the last neighbour until he has slept.
static func is_on() -> bool:
	return _world().get(DUSK, false) == true and _world().get(SLEPT, false) != true and MissionTracker.active_mission() == MISSION


static func is_cooking() -> bool:
	return is_on() and _world().get(SUPPER, false) != true


## Whether Amelia is to ask for the garden plot to be watered.
static func ask_due() -> bool:
	return MissionTracker.active_mission() == "EV-MQ-002" and _world().get(ASKED, false) != true and _world().get("garden_plot_watered", false) != true


func _process(delta: float) -> void:
	if _host.SCENE_ID == "home_floor1":
		_show_pot()
	if _busy or _host.scripted or _host.transitioning or _host.scene_dialogue.is_open or HudEvents.screen_open:
		_settle = maxf(_settle, 0.3)
		return
	_settle -= delta
	if _settle > 0.0:
		return
	_settle = 0.2
	if _host.SCENE_ID == "town_square" and MissionTracker.active_mission() == MISSION and _world().get(DUSK, false) != true and met() == NEIGHBOURS.size():
		_dusk()
	elif _host.SCENE_ID == "exterior_home" and ask_due():
		_busy = true
		await CoupleTalk.new().play(_host, ASK_DATA, ASKED, "")
		_busy = false


func _dusk() -> void:
	_busy = true
	_host.scripted = true
	_host.click_walker.cancel()
	_host.sprite.update_movement(Vector2.ZERO)
	_world()[DUSK] = true
	SaveSystem.save_game()
	await get_tree().create_timer(FALLS).timeout
	await _host.scene_dialogue.say(PlayerCharacter.NAME, LATE)
	HudEvents.notification_requested.emit(NOTICE)
	MissionTracker.update()
	_host.scripted = false
	_busy = false


## The stew on the stove, with its steam, while she cooks.
func _show_pot() -> void:
	var wanted := is_cooking()
	if wanted == (_pot != null):
		return
	if not wanted:
		_pot.queue_free()
		_pot = null
		return
	_pot = Node2D.new()
	_pot.name = "StewPot"
	_pot.position = POT_AT
	_pot.z_index = 6
	var pot := Sprite2D.new()
	pot.texture = load(ART % "stew_pot")
	pot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pot.scale = Vector2.ONE * POT_SCALE
	_pot.add_child(pot)
	_pot.add_child(_steam(Vector2(0, -8), 12.0))
	_host.add_child(_pot)


static func _steam(at: Vector2, wide: float) -> CPUParticles2D:
	var steam := CPUParticles2D.new()
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 32
	soft.height = 32
	steam.texture = soft
	steam.position = at
	steam.amount = 10
	steam.lifetime = 2.2
	steam.preprocess = 2.2
	steam.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	steam.emission_rect_extents = Vector2(wide, 2)
	steam.direction = Vector2.UP
	steam.spread = 12.0
	steam.gravity = Vector2.ZERO
	steam.initial_velocity_min = 12.0
	steam.initial_velocity_max = 20.0
	steam.scale_amount_min = 0.5
	steam.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	steam.color_ramp = fade
	return steam


## Supper, from a word at the stove to the empty bowls. Afterwards she goes up, and he is left by the table.
func supper() -> void:
	if _busy or not is_cooking():
		return
	_busy = true
	_host.scripted = true
	_host.click_walker.cancel()
	var talk: SceneDialogue = _host.scene_dialogue
	await talk.say("Amelia", [{"text": "There you are! I was about to send Charlie out to look for you.", "emotion": "happy"}])
	await talk.say("Oliver", [{"text": "I only meant to say hello. Then everybody had a story to tell.", "emotion": "smile"}])
	await talk.say("Amelia", [{"text": "You can tell me all of them. Sit down, supper's ready.", "emotion": "smile"}])
	await _fade_to(1.0)
	await _clear_stage()
	_world()[SUPPER] = true
	var was: Vector2 = _host.player.position
	_host.player.position = HIS_PLACE
	_host.player.modulate.a = 0.0
	var table := _sit_down()
	await _fade_to(0.0)
	var left := EATING
	while left > 0.0:
		SceneSounds.play("cutlery", 0.8)
		await get_tree().create_timer(CLINK).timeout
		left -= CLINK
	await talk.say("Oliver", [{"text": "This is the best thing I've eaten in weeks.", "emotion": "happy"}])
	await talk.say("Amelia", [
		{"text": "First supper in our own house. I think we'll be all right here.", "emotion": "smile"},
		{"text": "You look done in, and so am I. I'll go on up. Come to bed soon.", "emotion": "smile"}])
	await _fade_to(1.0)
	await _clear_stage()
	table.queue_free()
	_host.camera.make_current()
	_host.player.modulate.a = 1.0
	if not _host.click_walker.fits(HIS_PLACE):
		_host.player.position = was
	_host.sprite.face(Vector2.DOWN)
	_host.get_node("AmeliaCompanion").leave_him()
	SaveSystem.save_game()
	MissionTracker.update()
	await get_tree().create_timer(0.4).timeout
	await _fade_to(0.0)
	_host.scripted = false
	_busy = false


## The two of them behind the table, the table's own picture over them, and the supper on it.
func _sit_down() -> Node2D:
	var scene := Node2D.new()
	scene.name = "Supper"
	scene.z_index = 6
	for who in SEATS:
		var sprite := CharacterSprite.new()
		sprite.name = "Seated" + who
		sprite.animations_path = _host.sprite.animations_path if who == "Oliver" else PlayerCharacter.COMPANION_ANIMATIONS
		sprite.character_scale = _host.sprite.character_scale if who == "Oliver" else _host.PLAYER_SCALE * PlayerCharacter.COMPANION_SIZE
		sprite.position = SEATS[who]
		scene.add_child(sprite)
	_host.add_child(scene)
	for who in SEATS:
		scene.get_node("Seated" + who).face(Vector2.DOWN)
	var table := Sprite2D.new()
	var piece := AtlasTexture.new()
	piece.atlas = load(_host.SETTLED_PICTURE)
	piece.region = TABLE
	table.texture = piece
	table.centered = false
	table.position = TABLE.position
	scene.add_child(table)
	var laid := Sprite2D.new()
	laid.texture = load(ART % "laid_table")
	laid.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	laid.scale = Vector2.ONE * LAID_SCALE
	laid.position = LAID_AT
	scene.add_child(laid)
	var view := Camera2D.new()
	view.position = VIEW_AT
	view.zoom = _host.camera.zoom * VIEW_CLOSER
	scene.add_child(view)
	view.make_current()
	for x in [-39.0, 31.0]:
		scene.add_child(_steam(LAID_AT + Vector2(x, -2), 5.0))
	return scene


## Behind the black the eye-level room makes way for the real one.
func _clear_stage() -> void:
	_host.scene_dialogue.end_conversation()
	await get_tree().create_timer(0.35).timeout


func _fade_to(alpha: float) -> void:
	await create_tween().tween_property(_host.fade, "modulate:a", alpha, FADE).finished
