extends Node2D
## One room scene, driven by data/rooms/<room>.json. Covers the room's picture or
## floor, its solid objects, its exits (room-to-room transitions), its spawn points
## and its interactions. Scene changes use the same fade-and-switch as the rest of
## the game, through SaveSystem.

const ROOM_SCENES := {
	"exterior_home": "res://scenes/ExteriorHome.tscn",
	"temple_interior": "res://scenes/TempleInterior.tscn",
	"temple_courtyard": "res://scenes/TempleCourtyard.tscn",
	"cave_interior": "res://scenes/CaveInterior.tscn",
}
const SPEED := 180.0
## See exterior_home.gd: sized to the temple's door and benches.
var PLAYER_SCALE := PlayerCharacter.scale_for(115)
const INTERACT_RADIUS := 64.0
## How close the player must be to an exit to use it, measured from its zone.
const EXIT_MARGIN := 40.0

@export var room_id := "temple_interior"
## Set false in headless tests to check a transition without changing scene.
var change_scenes := true

var data: Dictionary
var player: CharacterBody2D
var sprite: CharacterSprite
var camera: Camera2D
var exits: Array[Dictionary] = []
var interactables: Array[Dictionary] = []
var nearby_exit: Dictionary = {}
var nearby_item: Dictionary = {}
## The exit the player arrived through. It stays off until the player steps away.
var locked_exit := ""
var transitioning := false
## The conversation screen (SceneDialogue), shared with the other scenes.
var scene_dialogue: SceneDialogue
## True while a line is on screen.
var dialogue_open: bool:
	get:
		return scene_dialogue != null and scene_dialogue.is_open
## SceneDialogue looks for this to find the room it belongs to. Rooms have no scripted scenes.
var scripted := false
var _prompt_text := ""
var fade: ColorRect
var tv_glow: ColorRect
var lamp_light: PointLight2D
var tv_on := false
var lamp_on := false


func _ready() -> void:
	_setup_input()
	data = _load_room(room_id)
	_build_background()
	_build_solids()
	_build_exits()
	_build_interactables()
	_build_player()
	_build_ui()
	_restore_room_state()
	_apply_spawn()
	_mark_visited()
	add_child(load("res://scripts/exit_arrows.gd").new(self)) # the arrows on the floor at every way in and out


func _load_room(id: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms/%s.json" % id))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[Room] Could not read the data for '%s'." % id)
		return {}
	return parsed


func _setup_input() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E, KEY_ENTER],
		"open_map": [KEY_M],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


# ---------------------------------------------------------------- building the room

func _size() -> Vector2:
	return Vector2(data.size[0], data.size[1])


func _build_background() -> void:
	if data.has("image"):
		# A static scene (scripts/build_visual_scenes.py) already holds the picture.
		if not has_meta("static_scene"):
			var picture := Sprite2D.new()
			picture.texture = load(data.image)
			picture.centered = false
			picture.z_index = -10
			add_child(picture)
	else:
		var floor_rect := ColorRect.new()
		floor_rect.size = _size()
		floor_rect.color = Color(data.get("floor_color", "#9a6b43"))
		floor_rect.z_index = -10
		add_child(floor_rect)
	# Covers hide a part of the picture (such as the hidden stairs) until the flag is set.
	for cover in data.get("covers", []):
		if cover.has("requires") and SaveSystem.state.world_state.get(cover.requires, false):
			continue
		var patch := Sprite2D.new()
		patch.texture = load(cover.image)
		patch.centered = false
		patch.position = Vector2(cover.pos[0], cover.pos[1])
		patch.z_index = -9
		add_child(patch)


func _build_solids() -> void:
	if has_meta("static_scene"):
		return  # the solids are nodes in the static scene
	for solid in data.get("solids", []):
		var r: Array = solid.rect
		var size := Vector2(r[2], r[3])
		var body := StaticBody2D.new()
		body.position = Vector2(r[0], r[1]) + size / 2
		var shape := CollisionShape2D.new()
		var rect_shape := RectangleShape2D.new()
		rect_shape.size = size
		shape.shape = rect_shape
		body.add_child(shape)
		add_child(body)
		if data.get("draw_solids", false):
			var visual := ColorRect.new()
			visual.size = size
			visual.position = -size / 2
			visual.color = Color(data.get("solid_color", "#5b3a24"))
			body.add_child(visual)


func _build_exits() -> void:
	for opening in data.get("exits", []):
		# An exit with a "requires" flag only appears once that flag is set in the save.
		if opening.has("requires") and not SaveSystem.state.world_state.get(opening.requires, false):
			continue
		exits.append(opening)


func _build_interactables() -> void:
	for item in data.get("interactables", []):
		var pos := Vector2(item.pos[0], item.pos[1])
		var marker := ColorRect.new()
		marker.size = Vector2(16, 16)
		marker.position = pos - marker.size / 2
		marker.color = Color(0.95, 0.75, 0.35, 0.5)
		add_child(marker)
		interactables.append({
			"id": item.id,
			"pos": pos,
			"label": item.label,
			"kind": item.get("kind", "inspect"),
			"text": item.get("text", ""),
		})
	# Lights and screens get a visible effect when switched on.
	tv_glow = ColorRect.new()
	tv_glow.color = Color(0.5, 0.7, 1.0, 0.25)
	tv_glow.visible = false
	tv_glow.z_index = 3
	if data.has("tv_rect"):
		var r: Array = data.tv_rect
		tv_glow.position = Vector2(r[0], r[1])
		tv_glow.size = Vector2(r[2], r[3])
	add_child(tv_glow)
	lamp_light = PointLight2D.new()
	lamp_light.texture = _light_texture()
	lamp_light.texture_scale = 2.2
	lamp_light.energy = 0.9
	lamp_light.color = Color(1.0, 0.85, 0.6)
	lamp_light.enabled = false
	if data.has("lamp_position"):
		var p: Array = data.lamp_position
		lamp_light.position = Vector2(p[0], p[1])
	lamp_light.z_index = 4
	add_child(lamp_light)


func _light_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	return texture


func _build_player() -> void:
	player = CharacterBody2D.new()
	player.z_index = 5
	var shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(18, 12)
	shape.shape = rect_shape
	shape.position = Vector2(0, -6)
	player.add_child(shape)
	sprite = CharacterSprite.new()
	sprite.animations_path = PlayerCharacter.ANIMATIONS
	sprite.character_scale = PLAYER_SCALE * PlayerCharacter.SIZE
	player.add_child(sprite)
	add_child(player)

	var picture := Vector2(data.size[0], data.size[1])
	camera = FitCamera.new(picture, PlayerCharacter.closeness(picture, PLAYER_SCALE), player, Vector2(0, -PLAYER_SCALE * PlayerCharacter.HEIGHT / 2.0))
	add_child(camera)
	camera.make_current()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	scene_dialogue = SceneDialogue.new()
	layer.add_child(scene_dialogue)
	scene_dialogue.talk_changed.connect(func(is_open: bool): HudEvents.dialogue_changed.emit(is_open))
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)


# ---------------------------------------------------------------- spawning and room state

func _apply_spawn() -> void:
	var spawn_id: String = SaveSystem.state.pending_spawn
	var spawns: Dictionary = data.get("spawns", {})
	var spawn: Array = spawns.get(spawn_id, data.get("default_spawn", [data.size[0] / 2.0, data.size[1] / 2.0]))
	player.position = Vector2(spawn[0], spawn[1])
	SaveSystem.state.pending_spawn = ""
	# Do not use the exit we arrived through until the player steps away from it.
	locked_exit = ""
	var came_from: String = SaveSystem.state.previous_room
	for opening in exits:
		if opening.to_room == came_from and came_from != "":
			locked_exit = opening.id
	SaveSystem.state.current_room = room_id
	var ways := exits.map(func(opening): return Rect2(opening.rect[0], opening.rect[1], opening.rect[2], opening.rect[3]))
	sprite.face(PlayerCharacter.facing_in(player.position, ways, Vector2(data.size[0], data.size[1])))


func _mark_visited() -> void:
	var visited: Array = SaveSystem.state.world_state.get("rooms_visited", [])
	if not (room_id in visited):
		visited.append(room_id)
	SaveSystem.state.world_state["rooms_visited"] = visited
	SaveSystem.save_game()


func _room_states() -> Dictionary:
	return SaveSystem.state.world_state.get("room_states", {})


func _restore_room_state() -> void:
	var mine: Dictionary = _room_states().get(room_id, {})
	tv_on = mine.get("tv_on", false)
	lamp_on = mine.get("lamp_on", false)
	tv_glow.visible = tv_on
	lamp_light.enabled = lamp_on


func _save_room_state() -> void:
	var states: Dictionary = SaveSystem.state.world_state.get("room_states", {})
	states[room_id] = {"tv_on": tv_on, "lamp_on": lamp_on}
	SaveSystem.state.world_state["room_states"] = states


# ---------------------------------------------------------------- movement and prompts

func _physics_process(_delta: float) -> void:
	var dir := Vector2.ZERO
	if not (transitioning or dialogue_open or HudEvents.screen_open):
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	move_player(dir)
	_update_prompts()


## Moves the player with the given direction. Also used by the headless tests.
func move_player(dir: Vector2) -> void:
	# The walking pace setting (HudEvents.walk_multiplier) scales the speed. A fast step is made as several move_and_slide
	# calls of about 3 px each, so the feet stop at a wall however fast he goes.
	var pace := HudEvents.walk_multiplier()
	var speed := SPEED * pace
	var pieces := maxi(ceili(pace), 1)
	for _i in pieces:
		player.velocity = dir * speed / pieces
		player.move_and_slide()
	player.velocity = dir * speed
	sprite.speed_scale = pace
	sprite.update_movement(dir)


func _zone_contains(zone: Array, margin: float) -> bool:
	var r := Rect2(zone[0], zone[1], zone[2], zone[3]).grow(margin)
	return r.has_point(player.position)


func _update_prompts() -> void:
	# Release the locked exit once the player has stepped clear of it.
	if locked_exit != "":
		for opening in exits:
			if opening.id == locked_exit and not _zone_contains(opening.rect, EXIT_MARGIN):
				locked_exit = ""

	nearby_exit = {}
	for opening in exits:
		if opening.id != locked_exit and _zone_contains(opening.rect, EXIT_MARGIN):
			nearby_exit = opening
			break

	nearby_item = {}
	var best := INTERACT_RADIUS
	for item in interactables:
		var d: float = player.position.distance_to(item.pos)
		if d < best:
			best = d
			nearby_item = item

	if transitioning or dialogue_open:
		_show_prompt("")
		return
	if not nearby_exit.is_empty():
		_show_prompt(nearby_exit.prompt)
	elif not nearby_item.is_empty():
		_show_prompt(_item_label(nearby_item))
	else:
		_show_prompt("")


## Tells the HUD which interaction is available here, or none ("").
func _show_prompt(text: String) -> void:
	if text != _prompt_text:
		_prompt_text = text
		HudEvents.interaction_changed.emit(text)


func _item_label(item: Dictionary) -> String:
	match item.id:
		"tv":
			return "Turn the TV off" if tv_on else "Turn the TV on"
		"floor_lamp":
			return "Switch the lamp off" if lamp_on else "Switch the lamp on"
	return item.label


# ---------------------------------------------------------------- interactions and exits

func _unhandled_input(event: InputEvent) -> void:
	if HudEvents.screen_open:
		return
	if event.is_action_pressed("open_map") and not (dialogue_open or transitioning) and change_scenes:
		get_tree().change_scene_to_file("res://scenes/WorldMap.tscn")
		return
	if not event.is_action_pressed("interact"):
		return
	if dialogue_open:
		scene_dialogue.advance()
	elif not nearby_exit.is_empty() and not transitioning:
		_go_through(nearby_exit)
	elif not nearby_item.is_empty() and not transitioning:
		_interact(nearby_item)


func _interact(item: Dictionary) -> void:
	match item.kind:
		"toggle_tv":
			tv_on = not tv_on
			tv_glow.visible = tv_on
			_show_dialogue(["The TV clicks on. A soft blue glow fills the room." if tv_on else "The TV clicks off."])
		"toggle_light":
			lamp_on = not lamp_on
			lamp_light.enabled = lamp_on
			_show_dialogue(["The lamp glows warmly." if lamp_on else "The lamp goes dark."])
		"sit":
			_show_dialogue([item.text])
		_:
			_show_dialogue([item.text])
	_save_room_state()
	SaveSystem.save_game()


func _go_through(opening: Dictionary) -> void:
	# Duplicate protection: one transition at a time.
	transitioning = true
	SaveSystem.state.previous_room = room_id
	SaveSystem.state.pending_spawn = opening.to_spawn
	SaveSystem.state.current_room = opening.to_room
	_save_room_state()
	SaveSystem.save_game()
	if not change_scenes:
		transitioning = false
		return
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.25)
	await tween.finished
	get_tree().change_scene_to_file(ROOM_SCENES[opening.to_room])


func _show_dialogue(lines: Array) -> void:
	scene_dialogue.say("", lines)
