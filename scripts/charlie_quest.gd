extends Node2D
## Charlie's Discovery (side quest S04). Petting Charlie in the settled house, once the story allows it, starts his walk. He then
## comes along outdoors, on Oliver's own trail like Coco (coco_follower.gd). On the beach he runs ahead with his nose down, from
## one place to the next (SPOTS), and waits at each until Oliver has looked; at the last he digs up a toy boat. Then he goes home.
## No class_name: add it with add_to(scene). Charlie has no collision, so he never blocks the way.
##
## Saved in world_state: side_begun (MissionTracker), charlie_at_beach, charlie_spot (how many places are looked at),
## charlie_boat_found. The boat is given again if a save has the flag and not the item.

const ID := "S04"
const PREFIX := "charlie:"
const HOUSE := "home_floor1"
const OUTDOORS := ["exterior_home", "town_square", "community_garden", "forest", "beach", "lighthouse_front", "viewpoint", "lake", "lake_nw", "lake_se", "lake_sw", "farm", "riverbank", "college", "neighbourhood",
	"old_mill", "town_hall", "mountain_trail", "school_garden", "campground"]
const ITEM := "toy_boat"
const BOND := 10
const LABEL := "Look"
## Where he stops on the beach, in picture pixels, and what Oliver says there.
const SPOTS := [
	{"at": Vector2(590, 648), "words": ["Old ashes, and somebody's fish supper. Charlie has read the whole menu."]},
	{"at": Vector2(318, 560), "words": ["Crab holes, all along the stones. He has put his nose in every one of them."]},
	{"at": Vector2(655, 352), "words": ["A crust of bread, gone hard. No, he does not want it. He is already pulling the other way."]},
	{"at": Vector2(848, 324), "words": ["This one is different. He will not leave it alone."]},
]
const START := ["He stops halfway, gets to his feet, and stares at the front door."]
const START_OLIVER := [{"text": "You can smell the sea from here, can't you?", "emotion": "smile"}, {"text": "Come on, then. The beach it is.", "emotion": "happy"}]
const AT_HOME := ["Charlie looks at you, then at the front door, then at you again."]
const ARRIVED := ["Nose down already. What have you got, boy?"]
const DIGGING := ["Easy, Charlie. Easy! There is something in there."]
const FOUND := [{"text": "A toy boat. Somebody carved this by hand, and somebody small must have cried over losing it.", "emotion": "surprised"},
	{"text": "There is a leaf cut into the side.", "emotion": "thinking"},
	{"text": "Good boy, Charlie. This one comes home with us.", "emotion": "happy"}]
const PATCH := preload("res://assets/environments/beach/sand_patch.png")
const HOLE := preload("res://assets/environments/beach/sand_hole.png")
const HOLE_BOAT := preload("res://assets/environments/beach/sand_hole_boat.png")
const DIG := preload("res://assets/audio/pets/dig.wav")
## The sand pictures are kept at twice the size they are drawn.
const ART_SCALE := 0.46
## Where Oliver stands to look: across the place from Charlie, clear of the sand that is dug.
const BESIDE := Vector2(50, 22)
## How far his body is from the place his nose is at.
const NOSE := 31.0
## How far behind Oliver he walks, and how fast he runs, in picture pixels (at Oliver's usual size, 100).
const LAG := 78.0
const RUN := 185.0
const JUMP := 160.0
const DIG_SECONDS := 2.6
const PRINT_GAP := 17.0
const PRINT_COLOUR := Color(0.3, 0.16, 0.06, 0.62)

var scene
var dog: DogSprite
## The place he is waiting at now, or -1.
var waiting := -1
var _trail := PackedVector2Array()
var _facing := Vector2.RIGHT
var _running := false
var _was_talking := false
var _arrived := false
var _prints: Array = [] # [point, angle]
var _sand: Sprite2D
var _sound := AudioStreamPlayer.new()


static func add_to(host: Node2D) -> void:
	if host.SCENE_ID == HOUSE or OUTDOORS.has(host.SCENE_ID):
		host.add_child(load("res://scripts/charlie_quest.gd").new(host))


func _init(host = null) -> void:
	scene = host
	name = "CharlieQuest"
	z_index = -9


static func on() -> bool:
	return MissionTracker.active_side().has(ID)


static func found() -> bool:
	return SaveSystem.state.world_state.get("charlie_boat_found", false) == true


## How many of the places on the beach have been looked at.
static func looked_at() -> int:
	return int(SaveSystem.state.world_state.get("charlie_spot", 0))


func _ready() -> void:
	_sound.stream = DIG
	_sound.bus = &"Sound"
	add_child(_sound)
	if found():
		if int(SaveSystem.state.inventory.get(ITEM, 0)) < 1:
			SaveSystem.add_item(ITEM)
		if scene.SCENE_ID == "beach":
			_put_sand(HOLE, SPOTS[-1].at)
	if on() and scene.SCENE_ID != HOUSE:
		_bring()


## Charlie beside Oliver, as he comes into a scene.
func _bring(existing: DogSprite = null) -> void:
	dog = existing
	if dog == null:
		dog = DogSprite.new()
		dog.name = "Charlie"
		dog.oliver_height = scene.PLAYER_SCALE * PlayerCharacter.HEIGHT
		scene.add_figure(dog)
		var side: Vector2 = scene.player.position + Vector2(-34, 6)
		dog.position = side if scene.click_walker.fits(side) else scene.player.position + Vector2(0, -4)
		_name_him.call_deferred()
	dog.stand(Vector2.RIGHT)
	_trail = PackedVector2Array([dog.position, scene.player.position])


func _name_him() -> void:
	var names = scene.get_node_or_null("NameTags")
	if names != null and is_instance_valid(dog):
		names.add_name(dog, "Charlie", scene.PLAYER_SCALE * PlayerCharacter.HEIGHT * 0.52)


func _physics_process(delta: float) -> void:
	if scene.SCENE_ID == HOUSE:
		_watch_house()
	if dog != null and is_instance_valid(dog) and not _running and waiting < 0 and not found():
		if scene.SCENE_ID == "beach" and _free():
			_lead()
		else:
			_follow(delta)
	_was_talking = scene.scene_dialogue.is_open


# ---------------------------------------------------------------- at home

## In the settled house petting him starts the walk when it can begin; while the walk is on he has other words.
func _watch_house() -> void:
	if not scene.settled or dog != null:
		return
	var item := _item("charlie")
	if item.is_empty():
		return
	if MissionTracker.can_begin_side(ID):
		item["action"] = PREFIX + "start"
	elif on():
		item["lines"] = AT_HOME


func _start() -> void:
	scene.scripted = true
	var stage = scene.scene_dialogue.stage
	stage.about = "charlie"
	var item := _item("charlie")
	var pets = null
	for child in scene.get_children():
		if child is HomePets:
			pets = child
	var him: DogSprite = pets.pets.charlie
	him.belly_rub()
	await scene.scene_dialogue.say("", item.lines)
	him.stand(Vector2.DOWN)
	await scene.scene_dialogue.say("", START)
	await scene.scene_dialogue.say("Oliver", START_OLIVER)
	stage.about = ""
	him.remove_from_group(DialogueStage.PETS)
	scene.interactables.erase(item)
	MissionTracker.note_talked_to("charlie")
	MissionTracker.begin_side(ID)
	scene.scripted = false
	_bring(him)


# ---------------------------------------------------------------- walking with Oliver

func _size() -> float:
	return dog.oliver_height / 100.0


## Along the way Oliver has walked, a little behind him.
func _follow(delta: float) -> void:
	var oliver: Vector2 = scene.player.position
	var last := _trail[_trail.size() - 1]
	if oliver.distance_to(last) > JUMP * maxf(1.0, _size()):
		dog.position = oliver + Vector2(0, -4)
		_trail = PackedVector2Array([dog.position, oliver])
	elif oliver.distance_to(last) >= 3.0:
		_trail.append(oliver)
	var behind := dog.position.distance_to(_trail[0])
	for i in range(1, _trail.size()):
		behind += _trail[i - 1].distance_to(_trail[i])
	var gap := behind - LAG * _size()
	var step := minf(gap * 6.0, RUN * 1.4 * _size() * HudEvents.walk_multiplier()) * delta if gap > 1.5 else 0.0
	_step_along(step)
	if step > 0.3 * _size():
		_stride(HudEvents.walk_multiplier())
	else:
		dog.stand(_facing)


## Takes him a step along the points of _trail, dropping those he has passed.
func _step_along(step: float) -> void:
	var from := dog.position
	while step > 0.0 and not _trail.is_empty():
		var d := dog.position.distance_to(_trail[0])
		if d <= step and _trail.size() > 1:
			dog.position = _trail[0]
			_trail.remove_at(0)
			step -= d
		else:
			dog.position = dog.position.move_toward(_trail[0], step)
			break
	var moved := dog.position - from
	if moved.length() > 0.2:
		# Turning only when he clearly goes another way, so he does not flicker on a slant.
		if _facing.dot(moved.normalized()) < 0.62:
			_facing = Vector2(signf(moved.x), 0) if absf(moved.x) >= absf(moved.y) else Vector2(0, signf(moved.y))


func _stride(pace: float) -> void:
	dog.speed_scale = pace
	dog.walk(_facing)


# ---------------------------------------------------------------- on the beach

## He runs to the next place and waits there.
func _lead() -> void:
	_running = true
	var world: Dictionary = SaveSystem.state.world_state
	if not world.get("charlie_at_beach", false):
		world["charlie_at_beach"] = true
		SaveSystem.save_game()
		MissionTracker.update()
	if not _arrived:
		_arrived = true
		# The prints of the way he has led already.
		for i in range(1, looked_at() + 1):
			if i < SPOTS.size():
				_print_way(SPOTS[i - 1].at, _way(_stand_at(i - 1), i))
		if looked_at() == 0:
			await scene.scene_dialogue.say("Oliver", ARRIVED)
	var next := looked_at()
	_trail = PackedVector2Array(_way(dog.position, next))
	var from := dog.position
	while is_inside_tree() and dog.position.distance_to(_stand_at(next)) > 1.0:
		var before := dog.position
		_step_along(RUN * HudEvents.walk_multiplier() * get_physics_process_delta_time())
		_stride(1.5 * HudEvents.walk_multiplier())
		if from.distance_to(dog.position) >= PRINT_GAP:
			_print_way(from, [dog.position])
			from = dog.position
		if dog.position == before:
			break
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	dog.speed_scale = 1.0
	dog.sniff()
	_facing = Vector2.RIGHT
	if next == SPOTS.size() - 1:
		_put_sand(PATCH, SPOTS[next].at)
	scene.interactables.append({"id": "charlie_spot", "pos": SPOTS[next].at + BESIDE, "label": LABEL, "action": PREFIX + "look"})
	waiting = next
	_running = false


## He stands to the left of a place, with his nose over it.
func _stand_at(index: int) -> Vector2:
	return SPOTS[index].at - Vector2(NOSE, -2)


func _way(from: Vector2, index: int) -> Array[Vector2]:
	var goals: Array[Vector2] = [_stand_at(index)]
	var way: Array[Vector2] = scene.click_walker.route(from, goals)
	if way.is_empty():
		way = goals
	way[way.size() - 1] = goals[0]
	return way


func _look() -> void:
	var at := waiting
	scene.scripted = true
	scene.interactables.erase(_item("charlie_spot"))
	await scene.scene_dialogue.say("Oliver", SPOTS[at].words)
	if at == SPOTS.size() - 1:
		await _dig_up()
	else:
		SaveSystem.state.world_state["charlie_spot"] = at + 1
		SaveSystem.save_game()
	scene.scripted = false
	waiting = -1


## Oliver steps back until he stands clear of where Charlie digs.
func _step_back() -> void:
	for i in 90:
		var from: Vector2 = scene.player.position
		var away: Vector2 = SPOTS[-1].at + BESIDE - from
		if from.x >= SPOTS[-1].at.x + BESIDE.x - 8.0 or away.length() < 6.0:
			break
		scene.move_player(away.normalized(), 0.0)
		await get_tree().physics_frame
	scene.move_player(Vector2.ZERO, 0.0)
	scene.sprite.face(Vector2.LEFT)


func _dig_up() -> void:
	await _step_back()
	dog.dig()
	_sound.play()
	await get_tree().create_timer(DIG_SECONDS / 2.0).timeout
	_put_sand(HOLE, SPOTS[-1].at)
	_sound.play()
	await get_tree().create_timer(DIG_SECONDS / 2.0).timeout
	_put_sand(HOLE_BOAT, SPOTS[-1].at)
	_sound.stop()
	dog.sit()
	await scene.scene_dialogue.say("Oliver", DIGGING)
	# The boat and the end of the quest are saved as one.
	SaveSystem.state.world_state["charlie_boat_found"] = true
	SaveSystem.state.world_state["charlie_spot"] = SPOTS.size()
	SaveSystem.add_item(ITEM)
	SaveSystem.add_affinity("charlie", BOND)
	_put_sand(HOLE, SPOTS[-1].at)
	HudEvents.item_view_requested.emit(ITEM)
	while HudEvents.screen_open:
		await get_tree().process_frame
	scene.scene_dialogue.story_moment()
	await scene.scene_dialogue.say("Oliver", FOUND)
	HudEvents.notification_requested.emit("Added: " + str(UiData.item(ITEM).get("name", "")))
	MissionTracker.update()


func _put_sand(texture: Texture2D, at: Vector2) -> void:
	if _sand == null:
		_sand = Sprite2D.new()
		_sand.name = "Sand"
		_sand.scale = Vector2.ONE * ART_SCALE
		add_child(_sand)
	_sand.texture = texture
	_sand.position = at + Vector2(6, 0)


# ---------------------------------------------------------------- his paw prints

func _print_way(from: Vector2, way: Array) -> void:
	for to in way:
		var steps := int(from.distance_to(to) / PRINT_GAP)
		for i in range(1, steps + 1):
			var along: Vector2 = (to - from).normalized()
			var side := along.orthogonal() * (3.2 if _prints.size() % 2 == 0 else -3.2)
			_prints.append([from + along * PRINT_GAP * i + side, along.angle() + PI / 2.0])
		from = to
	queue_redraw()


func _draw() -> void:
	for entry in _prints:
		draw_set_transform(entry[0], entry[1], Vector2.ONE * 1.35)
		draw_circle(Vector2(0, 1.2), 1.9, PRINT_COLOUR)
		for toe in [Vector2(-2.3, -1.0), Vector2(-0.9, -2.5), Vector2(0.9, -2.5), Vector2(2.3, -1.0)]:
			draw_circle(toe, 0.85, PRINT_COLOUR)
	draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- E

func _free() -> bool:
	return not (scene.scripted or scene.transitioning or scene.scene_dialogue.is_open or HudEvents.screen_open)


func _item(id: String) -> Dictionary:
	for item in scene.interactables:
		if item.id == id:
			return item
	return {}


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or _was_talking or not _free():
		return
	var action := String(scene.nearby.get("action", ""))
	if action.begins_with(PREFIX):
		get_viewport().set_input_as_handled()
		act(action)


## What E does at Charlie or at the place he waits by. Returns what was done, or "" for an action that is not this node's: a scene asks
## each of its nodes in turn until one answers (community_garden.gd).
func act(action: String) -> String:
	if action == PREFIX + "start" and MissionTracker.can_begin_side(ID):
		_start()
		return "start"
	if action == PREFIX + "look" and waiting >= 0:
		_look()
		return "look"
	return ""
