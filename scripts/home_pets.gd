class_name HomePets
extends Node
## Coco and Charlie on the ground floor, once Evelyn has left (data/home_pets.json). Each pet is a picture with no
## collision and an interactable on the host: E says its line and counts as meeting it (MissionTracker). Once the look
## around is done and both pets have been met, Amelia asks Oliver to bring the boxes in from the courtyard (MovingBoxes), and
## when they are in the two of them have their "Our New Home" talk (CS-003), once.

const DATA_PATH := "res://data/home_pets.json"
const CUTSCENE := "CS-003"
const DONE_FLAG := "our_new_home_done"
const MovingBoxes := preload("res://scripts/moving_boxes.gd")

var _host: Node2D
var _data: Dictionary
var _shown := false
var _busy := false
## True while Charlie's line is being read.
var _petting := false
## The pet pictures, by pet id, once they are shown.
var pets := {}


func _init(host: Node2D) -> void:
	_host = host
	_data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))


func _physics_process(_delta: float) -> void:
	var world: Dictionary = SaveSystem.state.world_state
	if not _shown and world.get("opening_stage", "") == "done":
		_show_pets()
	_watch_petting()
	_lift_pets()
	if (talk_pending() or request_pending()) and not _busy and not _host.scripted and not _host.transitioning \
			and not _host.scene_dialogue.is_open and not HudEvents.screen_open:
		if request_pending():
			_ask_for_boxes()
		else:
			_play_talk()


## Charlie rolls over for his belly rub while his line is up: the talk shows him close up (DialogueStage).
func _watch_petting() -> void:
	var petting: bool = _host.scene_dialogue.is_open and _host.nearby.get("id", "") == "charlie"
	if petting and not _petting and pets.has("charlie"):
		pets.charlie.belly_rub()
	_petting = petting


## True when the "Our New Home" talk should play: the boxes are in, and it has not played.
func talk_pending() -> bool:
	return _settled_enough() and SaveSystem.state.world_state.get(MovingBoxes.DONE, false) == true


## True when Amelia should ask for the boxes.
func request_pending() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return _settled_enough() and world.get(MovingBoxes.ASKED, false) != true and world.get(MovingBoxes.DONE, false) != true


## The look around is done and both pets are met, and the house is not theirs yet (CS-003).
func _settled_enough() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	if world.get("house_task", "") != "done" or world.get(DONE_FLAG, false) or SaveSystem.state.cutscenes_viewed.has(CUTSCENE):
		return false
	for pet in _data.pets:
		if not MissionTracker.condition_met("talked_to:" + pet.id):
			return false
	return true


func _show_pets() -> void:
	_shown = true
	for pet in _data.pets:
		var node: Node2D = _coco_sprite(pet) if pet.has("sheet") else _charlie()
		node.name = "Pet_" + pet.id
		# Just under the player (5), so Amelia is drawn over a pet she walks past.
		node.z_index = 4
		_host.add_figure(node)
		node.add_to_group(DialogueStage.PETS)
		node.set_meta("talk_id", pet.id)
		pets[pet.id] = node
		_host.interactables.append({"id": pet.id, "pos": Vector2.ZERO, "label": pet.label, "lines": pet.lines, "character": pet.id})
	_add_names()
	place_pets()


## Their names over them while Amelia or Oliver is near, as for the people of a scene (NameTags).
func _add_names() -> void:
	var names := _host.get_node_or_null("NameTags") as NameTags
	if names == null:
		names = NameTags.new(_host)
		_host.add_child(names)
	for pet in _data.pets:
		names.add_name(pets[pet.id], pet.name, _host.PLAYER_SCALE * PlayerCharacter.HEIGHT * pet.name_height)


## Puts each pet at its spot: its settled spot once the house is settled (HomeFloor1.settled), otherwise its first one.
## The pet's interactable moves with it.
func place_pets() -> void:
	var house_settled: bool = _host.get("settled") == true
	for pet in _data.pets:
		if not pets.has(pet.id):
			continue
		var spot: Array = pet.settled_pos if house_settled and pet.has("settled_pos") else pet.pos
		pets[pet.id].position = Vector2(spot[0], spot[1])
		for item in _host.interactables:
			if item.id == pet.id:
				item.pos = pets[pet.id].position


## A pet on top of something (Coco on the pouf) is drawn "settled_lift" above its spot, which stays on the floor in front, where Oliver
## can reach it and where it is sorted. Only there: a side quest may move her.
func _lift_pets() -> void:
	var names := _host.get_node_or_null("NameTags") as NameTags
	for pet in _data.pets:
		if not pet.has("settled_lift") or not pets.has(pet.id):
			continue
		var sprite: Sprite2D = pets[pet.id]
		var lift: float = pet.settled_lift if sprite.position == Vector2(pet.settled_pos[0], pet.settled_pos[1]) else 0.0
		sprite.offset.y = -sprite.texture.get_height() / float(sprite.vframes) / 2.0 - lift / sprite.scale.y
		if names != null and names.tags.has(sprite):
			names.tags[sprite].height = _host.PLAYER_SCALE * PlayerCharacter.HEIGHT * pet.name_height + lift


## Coco sitting, going through the pictures of her sheet in the order given with her. Her feet are at her position.
func _coco_sprite(pet: Dictionary) -> Node2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(pet.sheet)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS # drawn much smaller than her sheet
	var outline := ShaderMaterial.new()
	outline.shader = preload("res://shaders/ink_outline.gdshader")
	sprite.material = outline
	sprite.hframes = pet.frames[0]
	sprite.vframes = pet.frames[1]
	sprite.scale = Vector2.ONE * pet.scale * (_host.PLAYER_SCALE / 0.24)
	sprite.centered = true
	sprite.offset = Vector2(0, -sprite.texture.get_height() / float(pet.frames[1]) / 2.0)
	var order: Array = pet.get("order", range(pet.frames[0] * pet.frames[1]))
	var tween := sprite.create_tween().set_loops()
	tween.tween_method(func(f: float): sprite.frame = int(order[int(f) % order.size()]), 0.0, float(order.size()), order.size() / float(pet.fps))
	return sprite


## Charlie lying on the floor, thumping his tail (DogSprite), as tall against Oliver as a Labrador is.
func _charlie() -> Node2D:
	var dog := DogSprite.new()
	dog.oliver_height = _host.PLAYER_SCALE * PlayerCharacter.HEIGHT
	return dog


func _ask_for_boxes() -> void:
	_busy = true
	await CoupleTalk.new().play(_host, MovingBoxes.DATA, MovingBoxes.ASKED, "")
	_busy = false


func _play_talk() -> void:
	_busy = true
	var talk := CoupleTalk.new()
	await talk.play(_host, _data.our_new_home, DONE_FLAG, CUTSCENE)
	# With the talk over, the house is settled: the ground floor fades into its furnished picture.
	if _host.has_method("settle_with_fade"):
		_host.scripted = true
		await _host.settle_with_fade()
		_host.scripted = false
	_busy = false
