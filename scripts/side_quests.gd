extends Node
## The side quests that are told in small steps (data/side_quests.json): Café recipe (S01), Forgotten garden (S02), Lost postcards (S03),
## Coco's favourite corner (S05), Old photograph (S06), One ladder (S08), the five after it (S09 to S13) and what Walter says in The one that got away (S07; the fishing itself: fishing.gd). exterior_home.gd, the base of every walkable scene, adds one to each scene
## (no class_name; load it by path). Charlie's Discovery (S04) has its own script.
##
## The data has four lists. "steps": something Oliver can do at one place, or with one person or pet; "props": something that is drawn
## while its conditions hold; "looks": other words for something the scene already has;
## "nights" (below). A step is open while its quest is on, its "if" holds and its flag is not set; one with "begin" is open while
## the quest can be begun. The story always speaks first: a person with something new to say about it says that before a side quest.
## A step may first ask for a puzzle ("puzzle": an id of data/puzzles.json) or a screen ("screen"): it is done when that is solved, and can be
## tried again when it is left. "seat" draws a picture of people sitting in place of Oliver and Amelia while they talk. "nights" says where it is
## night, while its conditions hold (evening.gd asks night_in).
## The scene changes when the words begin, or at the line "refresh_at" of them (the heron leaves when the shutter closes),
## with the sound "change_sound" of scene_sounds.gd.
## What a step changes is saved before its words are shown, so nothing is lost or given twice when the game is closed in between.

const DATA := "res://data/side_quests.json"
const POUR := preload("res://assets/audio/garden/pour.wav")
const DIG := preload("res://assets/audio/pets/dig.wav")
## How long a picture of people sitting is shown by itself, before and after they talk.
const SEAT_REST := 2.2
const PUZZLE := "res://scripts/puzzle.gd"
const STARS := "res://scripts/ui/star_drawing.gd"
const WOMAN := "res://assets/characters/hooded_woman/standing_unhooded.png"

static var _data := {}

var scene: Node2D
var _steps: Array = []
var _props: Array = []
var _looks: Array = []
var _own_lines := {} # id of a thing of the scene -> what it says by itself
var _drawn := {} # index of the prop -> its node
var _busy := false
var _timer := 0.0
var _sound := AudioStreamPlayer.new()


func _init(host: Node2D = null) -> void:
	scene = host
	name = "SideQuests"


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data


## Whether a list of conditions holds: those of ScenePeople, and "on:<quest>".
static func holds(conditions: Array) -> bool:
	for condition in conditions:
		var text := str(condition)
		var no := text.begins_with("!")
		var bare := text.substr(1) if no else text
		var yes: bool
		if bare.begins_with("on:"):
			yes = MissionTracker.active_side().has(bare.substr(3))
		else:
			yes = ScenePeople.holds(bare)
		if yes == no:
			return false
	return true


static func is_open(step: Dictionary) -> bool:
	if step.has("flag") and SaveSystem.state.world_state.get(step.flag, false) == true:
		return false
	var its_turn: bool = MissionTracker.can_begin_side(step.quest) if step.get("begin", false) else MissionTracker.active_side().has(step.quest)
	return its_turn and holds(step.get("if", []))


## Whether a quest has made it night in this scene.
static func night_in(scene_id: String) -> bool:
	for night in data().get("nights", []):
		if scene_id in night.scenes and holds(night.if):
			return true
	return false


func _ready() -> void:
	_sound.bus = &"Sound"
	add_child(_sound)
	_steps = data().steps.filter(func(step): return step.scene == scene.SCENE_ID)
	_props = data().props.filter(func(prop): return prop.scene == scene.SCENE_ID)
	_looks = data().get("looks", []).filter(func(look): return look.scene == scene.SCENE_ID)
	refresh.call_deferred() # after the scene's people and pets


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.2 and not _busy:
		_timer = 0.0
		refresh()


## Puts the open steps on the scene's list of things to use, and draws the props that are there now.
func refresh() -> void:
	var taken := {}
	for step in _steps:
		if not step.has("who"):
			_offer_place(step)
	for item in scene.interactables:
		if item.has("character") and item.has("side"):
			item.erase("side")
	for step in _steps:
		if step.has("who") and not taken.has(step.who) and is_open(step):
			var item := _person(step.who)
			if not item.is_empty() and not _story_first(item):
				item["side"] = step.id
				taken[step.who] = true
	_choose_looks()
	for i in _props.size():
		var here := holds(_props[i].get("if", []))
		if here and not _drawn.has(i):
			_drawn[i] = _draw_prop(_props[i])
		elif not here and _drawn.has(i):
			_take_away(_drawn[i], _props[i])
			_drawn.erase(i)
	_place_coco()


## What the things of the scene say now: a quest's words while they hold, else their own.
func _choose_looks() -> void:
	for look in _looks:
		for item in scene.interactables:
			if item.id == look.id and not _own_lines.has(look.id):
				_own_lines[look.id] = item.lines
	for item in scene.interactables:
		if _own_lines.has(item.id):
			item.lines = _own_lines[item.id]
			for look in _looks:
				if look.id == item.id and holds(look.get("if", [])):
					item.lines = look.lines


func _offer_place(step: Dictionary) -> void:
	var id: String = "side_" + step.id
	var at := -1
	for i in scene.interactables.size():
		if scene.interactables[i].id == id:
			at = i
	if is_open(step) and at < 0:
		scene.interactables.push_front({"id": id, "pos": Vector2(step.pos[0], step.pos[1]), "label": step.label, "side": step.id})
	elif not is_open(step) and at >= 0:
		scene.interactables.remove_at(at)


func _person(id: String) -> Dictionary:
	for item in scene.interactables:
		if item.get("character", "") == id:
			return item
	return {}


## True while the person has words of their own not yet said (meeting them, or the story), and while there is a small kindness to do
## for Coco at home (ambient_events.gd).
func _story_first(item: Dictionary) -> bool:
	if item.character == "coco":
		for child in scene.get_children():
			if child.has_method("coco_now"):
				return child.coco_now() != "pet" or not "pet" in child.cares()
	return item.has("flag") and SaveSystem.state.world_state.get(item.flag, false) != true


## Coco sleeps wherever the quest has her: she is not also on her spot downstairs, and moves to her corner when it is hers.
func _place_coco() -> void:
	var coco := scene.find_child("Pet_coco", true, false) as Node2D
	if coco == null:
		return
	var away: bool = MissionTracker.active_side().has("S05") and not SaveSystem.state.world_state.get("coco_nap_garden", false)
	coco.visible = not away
	var corner: Array = data().coco_corner
	var item := _person("coco")
	if not item.is_empty():
		if away and item.pos != Vector2(-9999, -9999):
			item.pos = Vector2(-9999, -9999)
		elif not away and holds(["flag:coco_nap_garden"]):
			coco.position = Vector2(corner[0], corner[1])
			item.pos = coco.position


# ---------------------------------------------------------------- doing a step

## Called by the scene when Oliver uses something that carries a side quest's step.
func play(id: String) -> void:
	for step in _steps:
		if step.id == id and is_open(step) and not _busy:
			await _do(step)
			return


func _do(step: Dictionary) -> void:
	_busy = true
	scene.scripted = true
	var seat := _sit(step.seat) if step.has("seat") else null
	if seat != null: # the two of them, before the screen covers the picture
		await get_tree().create_timer(SEAT_REST).timeout
	if not await _solved(step):
		_stand_up(seat)
		scene.scripted = false
		_busy = false
		return
	var world: Dictionary = SaveSystem.state.world_state
	if step.has("flag"):
		world[step.flag] = true
	for flag in step.get("also", []):
		world[flag] = true
	if step.has("day_key"):
		world[step.day_key] = int(SaveSystem.state.day)
	for item in step.get("take", []):
		SaveSystem.remove_item(item, 1)
	for item in step.get("give", []):
		SaveSystem.add_item(item)
	if step.has("decoration") and not SaveSystem.state.home_decorations.has(step.decoration):
		SaveSystem.state.home_decorations.append(step.decoration)
	if step.has("fame"):
		load("res://scripts/fishing_log.gd").add_fame(int(step.fame))
	for who in step.get("affinity", {}):
		SaveSystem.add_affinity(who, int(step.affinity[who]))
	SaveSystem.save_game()
	if step.has("sound"):
		_sound.stream = POUR if step.sound == "pour" else DIG
		_sound.play()
	var change_at := int(step.get("refresh_at", 0))
	if change_at == 0:
		refresh()
	if step.has("who"):
		_face(step.who)
	var stage: DialogueStage = scene.scene_dialogue.stage
	if step.get("who", "") == "coco":
		stage.about = "coco"
	var talk: Array = step.get("talk", [])
	scene.scene_dialogue.conversation(talk.map(func(part): return [part[0]]))
	for i in talk.size():
		if i > 0 and i == change_at:
			refresh()
			if step.has("change_sound"): # heard as it changes (the match that lights the lantern)
				SceneSounds.play(step.change_sound)
		var part: Array = talk[i]
		await scene.scene_dialogue.say(part[0], part.slice(1))
	if step.has("show"):
		HudEvents.item_view_requested.emit(step.show)
		await get_tree().process_frame
		while HudEvents.screen_open:
			await get_tree().process_frame
	for item in step.get("give", []):
		HudEvents.notification_requested.emit("New item: " + str(UiData.item(item).get("name", item)))
	if step.get("begin", false):
		MissionTracker.begin_side(step.quest)
	else:
		MissionTracker.update()
	stage.about = ""
	if seat != null: # and once more, when all is said
		await get_tree().create_timer(SEAT_REST).timeout
	_stand_up(seat)
	scene.scripted = false
	_busy = false
	refresh()


## Opens the step's puzzle or screen and waits until it is closed. True when there is none, or it is solved.
func _solved(step: Dictionary) -> bool:
	if step.has("puzzle"):
		var puzzles = load(PUZZLE)
		if not puzzles.solved(step.puzzle):
			HudEvents.puzzle_requested.emit(step.puzzle)
			await get_tree().process_frame
			while HudEvents.screen_open:
				await get_tree().process_frame
		return puzzles.solved(step.puzzle)
	if step.has("screen"):
		var screen = load(STARS).new()
		add_child(screen)
		var done: bool = await screen.finished
		screen.queue_free()
		return done
	return true


func _sit(seat: Dictionary) -> Node2D:
	var pair := _draw_prop(seat.merged({"id": "seat"}))
	scene.player.visible = false
	_set_companion_aside(true)
	return pair


func _stand_up(pair: Node2D) -> void:
	if pair != null:
		pair.queue_free()
		scene.player.visible = true
		_set_companion_aside(false)


func _set_companion_aside(on: bool) -> void:
	var amelia := scene.get_node_or_null("AmeliaCompanion")
	if amelia != null:
		amelia.aside = on
		amelia._look()


func _face(who: String) -> void:
	var item := _person(who)
	if not item.is_empty() and item.pos.distance_to(scene.player.position) < 300.0:
		scene.sprite.face(item.pos - scene.player.position)


# ---------------------------------------------------------------- what is drawn

## A prop with "leave" goes off across the picture before it is gone (the heron flies up); any other is simply taken away.
func _take_away(node: Node2D, prop: Dictionary) -> void:
	if not prop.has("leave"):
		node.queue_free()
		return
	var sprite := node.get_child(0) as Sprite2D
	sprite.texture = load(prop.leave.image)
	sprite.scale = Vector2.ONE * float(prop.leave.height) / sprite.texture.get_height()
	node.z_index = 30
	var away := create_tween().set_parallel(true)
	away.tween_property(node, "position", Vector2(prop.leave.to[0], prop.leave.to[1]), float(prop.leave.seconds)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for beat in int(prop.leave.seconds * 2.0): # the wings
		away.tween_property(sprite, "scale:y", sprite.scale.y * (0.72 if beat % 2 == 0 else 1.0), 0.5).set_delay(beat * 0.5)
	away.chain().tween_callback(node.queue_free)


## Lights that show in the dark: [x, y, how far each reaches, and how bright (1 when left out)], coming on one after another.
func _draw_glows(glows: Array) -> Node2D:
	var holder := Node2D.new()
	holder.z_index = 40
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var texture: Texture2D = load("res://scripts/evening.gd")._glow()
	for i in glows.size():
		var light := Sprite2D.new()
		light.texture = texture
		light.material = add
		light.position = Vector2(glows[i][0], glows[i][1])
		light.scale = Vector2.ONE * glows[i][2] * 2.0 / texture.get_width()
		var bright: float = glows[i][3] if glows[i].size() > 3 else 1.0
		light.modulate = Color(bright, bright * 0.82, bright * 0.5, 0.0) if bright > 1.0 else Color(1, 1, 1, 0) # the night is blue: a bright one stays warm
		holder.add_child(light)
		holder.create_tween().tween_property(light, "modulate:a", 1.0, 0.8).set_delay(i * 0.35)
	return holder


func _draw_prop(prop: Dictionary) -> Node2D:
	if prop.has("glows"):
		var lights := _draw_glows(prop.glows)
		lights.name = "Side_" + str(prop.id)
		scene.add_child(lights)
		return lights
	var holder := Node2D.new()
	holder.name = "Side_" + str(prop.id)
	holder.position = Vector2(prop.pos[0], prop.pos[1])
	holder.z_index = 0 if scene.DEPTH_SORTED else 3
	if prop.has("soil"):
		# Dug earth, flat on the ground: under everyone.
		var earth := Polygon2D.new()
		earth.polygon = PackedVector2Array(prop.soil.map(func(p): return Vector2(p[0], p[1])))
		earth.color = Color(0.27, 0.16, 0.09, 0.94)
		earth.z_index = -5
		earth.z_as_relative = false
		holder.position = Vector2.ZERO
		holder.add_child(earth)
		var corners := earth.polygon
		for i in range(1, 6): # furrows
			var line := Line2D.new()
			line.points = PackedVector2Array([corners[0].lerp(corners[3], i / 6.0), corners[1].lerp(corners[2], i / 6.0)])
			line.width = 3.0
			line.default_color = Color(0.17, 0.09, 0.05, 0.6)
			earth.add_child(line)
	elif prop.get("coco", false):
		var cat := Sprite2D.new()
		cat.texture = load("res://assets/characters/coco_sit.png")
		cat.hframes = 4
		cat.vframes = 2
		cat.frame = 7
		cat.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		cat.scale = Vector2.ONE * 0.26 * scene.PLAYER_SCALE / 0.24
		cat.offset = Vector2(0, -cat.texture.get_height() / 4.0)
		holder.add_child(cat)
		holder.add_to_group(DialogueStage.PETS)
		holder.set_meta("talk_id", "coco")
	elif prop.get("woman", false):
		# As at lantern evening: her feet are on row 640 of the picture's 667.
		var woman := Sprite2D.new()
		woman.texture = load(WOMAN)
		woman.offset = Vector2(0, -307.5)
		woman.scale = Vector2.ONE * scene.PLAYER_SCALE * PlayerCharacter.SIZE * 1.04
		holder.add_child(woman)
	else:
		var sprite := Sprite2D.new()
		sprite.texture = load(prop.image)
		sprite.scale = Vector2.ONE * float(prop.height) / sprite.texture.get_height()
		sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0)
		sprite.position.y = prop.get("drop", 0.0) # lower than its place in the order: whoever stands on it is drawn over it
		holder.add_child(sprite)
		if prop.has("tint"):
			sprite.modulate = Color(prop.tint[0], prop.tint[1], prop.tint[2])
	if prop.has("solid"): # nobody walks over it
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(prop.solid[0], prop.solid[1])
		body.add_child(shape)
		holder.add_child(body)
	scene.add_figure(holder)
	if not scene.DEPTH_SORTED:
		holder.z_index = 3
	if prop.get("flat", false): # lies on the ground, under everyone
		holder.z_index = -5
		holder.z_as_relative = false
	if prop.has("z"): # over the light of a fire they sit in front of
		holder.z_index = int(prop.z)
	return holder
