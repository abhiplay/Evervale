extends "res://scripts/exterior_home.gd"
## The Community Garden (the map place "greenhouse"), entered from the town map. It holds the old shed with the watering can
## that A Garden of Our Own (EV-MQ-002) needs, and it is where Something in the Mud (EV-EVT-010, scripts/mud_event.gd) happens.
## The gate at the bottom goes back to the map. No door.
##
## The backdrop is the painted top-down garden (assets/environments/garden/community_garden.webp). The flat shed painted
## in it is hidden; the shed stands there as a picture of its own, closed or (world_state shed_opened) open (garden/shed_front_*.png), laid
## exactly over it. Collision is data/community_garden_collision.json, drawn from the painted layout (the path, the clearing
## and the mud verge are walkable).
##
## The shed: locked for Oliver until Henry has told him it is open (world_state henry_shed_told); then "Open the shed" gives the
## old watering can once (world_state shed_opened).

## Seen from the front, closed and open, over the ground that hides the flat shed of the backdrop (tools/draw_shed.gd).
const SHED_CLOSED_TEXTURE := "res://assets/environments/garden/shed_front_closed.png"
const SHED_OPEN_TEXTURE := "res://assets/environments/garden/shed_front_open.png"
const SHED_GROUND_TEXTURE := "res://assets/environments/garden/shed_ground.png"
const SHED_GROUND_AT := Vector2(1010, 0)
const SHED_SCALE := 0.5
## Top-left of shed_open.png on the picture: its roof covers the painted roof (about x 1100-1345, y 70-250).
const SHED_TOP_LEFT := Vector2(1082, 49)
## The open shed sorts at the bottom of the shed's solid (not the bottom of its doors), so Oliver standing in front of it is drawn in front.
const SHED_BASE_Y := 285.0
## Where Oliver stands to use the shed: on the mud verge in front of its doors.
const SHED_USE := Vector2(1230, 334)

## The Forgotten Shed (EV-MQ-003). Once EV-MQ-002 is complete the opened shed offers four things, all inspectable in any order and
## again on every visit: put the can back (the "shed" spot above), the journal, the photograph, the pressed flower. Each sets its
## flag first, then discovers its evidence (SaveSystem.discover_evidence) and opens its viewer. When all four flags hold, the
## reward is granted once (recipe_garden_tonic is its one-shot flag, written first) and MissionTracker completes the mission.
## The journal, the photograph and the flower lie on the workbench beside the shed (garden/shed_bench.png, made by tools/make_shed_bench.gd),
## which is there as long as they can be looked at; each spot is where Oliver stands in front of its thing.
const SHED_MISSION := "EV-MQ-003"
const BENCH_TEXTURE := "res://assets/environments/garden/shed_bench.png"
## The middle of the bench's foot, how wide it is drawn, and the ground it takes up.
const BENCH_AT := Vector2(1030, 300)
const BENCH_WIDE := 128.0
const BENCH_SOLID := Rect2(970, 268, 120, 30)
const SHED_SPOTS := [
	{"id": "shed_journal", "pos": Vector2(992, 352), "label": "Look at the old journal", "flag": "shed_journal_read"},
	{"id": "shed_photo", "pos": Vector2(1029, 352), "label": "Look at the photograph", "flag": "shed_photo_seen"},
	{"id": "shed_flower", "pos": Vector2(1067, 352), "label": "Look at the pressed flower", "flag": "shed_flower_seen"},
]
const SHED_JOURNAL_ITEM := "journal_hale_pages"
const SHED_PHOTO_ID := "EV-PH-01"
const SHED_JOURNAL_ID := "EV-CL-004"
const SHED_LINES := {
	"can": ["The can goes back on its shelf, where it has stood for years.", "The shed feels less abandoned with it there."],
	"journal": [
		["Oliver", "A gardening journal, in a careful hand. Plant notes, sketches of roots, and a name inside the cover: Arthur Hale."],
		["Amelia", {"text": "This is his wife's writing, I think. Listen: \"This garden must never be allowed to die.\"", "emotion": "thinking", "voice": "amelia_her_writing"},
			{"text": "And these aren't ordinary plants, Oliver. I don't know half of them.", "emotion": "surprised"}],
	],
	"photo": [
		["Oliver", {"text": "This is it. This is what she was looking at.", "emotion": "surprised"},
			"A man, a woman and their little girl, among young raised beds. That's our old watering can beside them."],
		["Amelia", {"text": "They look so happy. And there, at the edge: that flower shouldn't be blooming at this time of year.", "emotion": "thinking"}],
	],
	"flower": [
		["Amelia", {"text": "A pressed flower. Look at the root. I've never seen one grow like that.", "emotion": "surprised"},
			{"text": "And its colour says it bloomed out of season.", "emotion": "thinking"}],
	],
}
const SHED_AGAIN := {
	"journal": "The Hale family's gardening journal. I will leave it where it is.",
	"photo": "The Hale family in the garden, with the little girl and the old can.",
	"flower": "The pressed flower, its odd roots, and a bloom out of season.",
}
const SHED_DONE_TALK := [
	["Oliver", "That is everything on the workbench. There was a packet of old seeds behind the journal, with a garden tonic recipe on the back."],
	["Amelia", {"text": "A whole family, Oliver. Their garden, their names, their little girl. And nobody has said a word about them.", "emotion": "thinking", "voice": "amelia_whole_family"},
		{"text": "Who were the Hales? And who is that woman in the hood?", "emotion": "thinking", "voice": "amelia_who_is_she"}],
	["Oliver", {"text": "She came here for that photograph. She knew them, or she knows what became of them.", "emotion": "thinking", "voice": "oliver_that_photograph"},
		{"text": "I'll go and ask in the town. Elder Ashby sits by the bench in the square, and they say he knows all the old names.", "emotion": "neutral"}],
	["Amelia", {"text": "Then start with him. And tell me everything when you get home.", "emotion": "smile"}],
]
## Before the two of them have come back together (shed_stranger.gd).
const SHED_DARK := "It's too dark to make anything out. Tomorrow, in daylight, and with Amelia."
const ShedStranger := preload("res://scripts/shed_stranger.gd")

var _shed_busy := false
var _mud: Node
var _shed_open_sprite: Sprite2D
var _shed_closed_sprite: Sprite2D
var _shed_spots_on := false
var _bench: Sprite2D
var _bench_shape: CollisionShape2D


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/garden/community_garden.webp"
	COLLISION_DATA = "res://data/community_garden_collision.json"
	IMAGE_SIZE = Vector2(1672, 941)
	PLAYER_SCALE = PlayerCharacter.scale_for(120)
	SPAWN_DEFAULT = Vector2(798, 770)
	SPAWN_FROM_MAP = Vector2(798, 770)
	SPAWNS = {
		"from_map": Vector2(798, 770),
	}
	GATE_RECT = Rect2(735, 895, 125, 46)
	HAS_DOOR = false
	MAP_PLACE = "greenhouse"
	SCENE_ID = "community_garden"


func _ready() -> void:
	super()
	interactables.append({"id": "shed", "pos": SHED_USE, "label": "Look at the shed", "action": "shed"})
	_mud = load("res://scripts/mud_event.gd").new(self)
	add_child(_mud)
	add_child(load("res://scripts/coco_follower.gd").new(self))  # Coco follows Oliver while the quest is on
	if ResourceLoader.exists("res://scripts/memory_tray.gd"):
		add_child(load("res://scripts/memory_tray.gd").new(self))  # the cutting tray of The Living Garden (EV-MQ-010)
	if ResourceLoader.exists("res://scripts/ambient_events.gd"):
		add_child(load("res://scripts/ambient_events.gd").new(self)) # the optional small events
	if shed_things_available():
		_grant_shed_reward()  # a reward the last visit did not get to grant (the flags are all set, the recipe flag is not)


## The shed stands in the sorted group with its base at the foot of its doors, so Oliver walks in front of it: closed until it has
## been opened, then open. The ground under it hides the shed painted in the backdrop.
func _build_ground() -> void:
	super()
	var ground := Sprite2D.new()
	ground.name = "ShedGround"
	ground.texture = load(SHED_GROUND_TEXTURE)
	ground.centered = false
	ground.position = SHED_GROUND_AT
	ground.z_index = -9
	add_child(ground)
	var opened: bool = SaveSystem.state.world_state.get("shed_opened", false) == true
	_shed_closed_sprite = _shed_sprite("ShedClosed", SHED_CLOSED_TEXTURE, not opened)
	_shed_open_sprite = _shed_sprite("ShedOpen", SHED_OPEN_TEXTURE, opened)
	_bench = Sprite2D.new()
	_bench.name = "ShedBench"
	_bench.texture = load(BENCH_TEXTURE)
	_bench.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bench.scale = Vector2.ONE * (BENCH_WIDE / _bench.texture.get_width())
	_bench.offset = Vector2(0, -_bench.texture.get_height() / 2.0)
	_bench.position = BENCH_AT
	_bench.visible = false
	_depth_root.add_child(_bench)
	var shadow := Sprite2D.new()
	shadow.texture = _shadow_texture()
	shadow.scale = Vector2(BENCH_WIDE * 1.15, 34) / shadow.texture.get_size()
	shadow.position = Vector2(0, -8) / _bench.scale
	shadow.scale /= _bench.scale
	shadow.modulate = Color(0, 0, 0, 0.5)
	shadow.show_behind_parent = true
	_bench.add_child(shadow)
	var body := StaticBody2D.new()
	body.position = BENCH_SOLID.get_center()
	_bench_shape = CollisionShape2D.new()
	_bench_shape.shape = RectangleShape2D.new()
	_bench_shape.shape.size = BENCH_SOLID.size
	_bench_shape.disabled = true
	body.add_child(_bench_shape)
	add_child(body)


func _shed_sprite(called: String, path: String, on: bool) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = called
	sprite.texture = load(path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.centered = false
	sprite.scale = Vector2.ONE * SHED_SCALE
	sprite.offset = Vector2(0, -(SHED_BASE_Y - SHED_TOP_LEFT.y) / SHED_SCALE)
	sprite.position = Vector2(SHED_TOP_LEFT.x, SHED_BASE_Y)
	sprite.visible = on
	_depth_root.add_child(sprite)
	return sprite


func _do_action(action: String) -> void:
	if action == "shed":
		_use_shed()
	elif action.begins_with("shed_"):
		_look_in_shed(action.substr(5))
	elif action.begins_with("mud_") and _mud != null:
		_mud.inspect(action.substr(4))
	else:
		# Anything else belongs to a phase node, as in woodland_scene.gd.
		for child in get_children():
			if child.has_method("act") and String(child.act(action)) != "":
				break


## The prompt of the shed is honest at each stage: "Look at the shed" while it is locked, "Open the shed" once it can be
## opened (Henry told and the mud event done), "Shed (empty)" after.
func _update_nearby() -> void:
	var world: Dictionary = SaveSystem.state.world_state
	_sync_shed_spots()
	for item in interactables:
		if item.get("id", "") == "shed":
			if shed_things_available() and world.get("shed_can_returned", false) != true \
					and int(SaveSystem.state.inventory.get("watering_can", 0)) > 0:
				item["label"] = "Put the watering can back"
			elif world.get("shed_opened", false) == true:
				item["label"] = "Shed (empty)" if not shed_things_available() else "Shed"
			elif world.get("henry_shed_told", false) == true and world.get("mud_event_done", false) == true:
				item["label"] = "Open the shed"
			else:
				item["label"] = "Look at the shed"
	super()


## A click on a clue's glint also counts as a click on that clue (the carved tree's glint lies right of its foot point).
func click_target(point: Vector2) -> Dictionary:
	if _mud != null and _mud.started():
		for thing in _mud.THINGS:
			var glint: Vector2 = thing.glint
			if _mud.seen().has(thing.id):
				continue # a clue already looked at no longer pulls clicks (its glint covers the shed's journal and photo spots)
			if Rect2(glint.x - 50.0, glint.y - 130.0, 100.0, 160.0).has_point(point):
				return {"pos": thing.pos, "interact": true}
	return super(point)


## The shed: locked before Henry's tip; locked until the mud event is done; then the can once.
func _use_shed() -> void:
	if _shed_busy:
		return
	var world: Dictionary = SaveSystem.state.world_state
	# A click-walk to the shed crosses the mud verge: while the event starts or runs, add no second dialogue.
	if world.get("henry_shed_told", false) == true and world.get("mud_event_done", false) != true \
			and (scene_dialogue.is_open or (_mud != null and (_mud._busy or _mud.eligible() or Time.get_ticks_msec() < _mud.quiet_until))):
		return
	_shed_busy = true
	if world.get("henry_shed_told", false) != true:
		await scene_dialogue.say("Oliver", [
			"The door is locked, and I can not see a key anywhere.",
			"Someone in town must know about this shed. I should ask around.",
		])
	elif world.get("mud_event_done", false) != true:
		await scene_dialogue.say("Oliver", [
			"The door is locked. Something is off around here; I should look at the tracks by the path first.",
		])
	elif world.get("shed_opened", false) == true:
		if shed_things_available() and world.get("shed_can_returned", false) != true:
			if int(SaveSystem.state.inventory.get("watering_can", 0)) > 0:
				await _return_can()
			else:
				await scene_dialogue.say("Oliver", ["The can should be in my things. I will look for it at the cottage."])
		elif shed_things_available():
			await scene_dialogue.say("Oliver", ["The can is back on its shelf. The workbench still has the old gardening things."])
		else:
			await scene_dialogue.say("Oliver", ["Nothing else in here but dust and old flowerpots."])
	else:
		# The flag first, then the can, so the can can only be taken once.
		world["shed_opened"] = true
		_shed_open_sprite.visible = true
		_shed_closed_sprite.visible = false
		if int(SaveSystem.state.inventory.get("watering_can", 0)) == 0:
			SaveSystem.add_item("watering_can")
		SaveSystem.save_game()
		HudEvents.notification_requested.emit("Added to your inventory: " + String(UiData.item("watering_can").get("name", "Old watering can")))
		MissionTracker.update()
		await scene_dialogue.say("Oliver", [
			"Henry was right: the key is in the lock, and it turns.",
			"And there it is, a dented tin watering can on the shelf. Amelia will like it.",
		])
	_shed_busy = false


## True once EV-MQ-002 is complete and the shed has been opened, while EV-MQ-003 is on and for good after it: the shed things
## are inspectable then, in any order, and never go away.
func shed_things_available() -> bool:
	var state: Dictionary = SaveSystem.state
	if state.world_state.get("shed_opened", false) != true:
		return false
	return state.completed_missions.has(SHED_MISSION) or MissionTracker.active_mission() == SHED_MISSION


## They wait for the day after the hooded woman, when Amelia is with him; once the mission is done they stay open.
func shed_things_open() -> bool:
	return shed_things_available() and (SaveSystem.state.completed_missions.has(SHED_MISSION) or ShedStranger.together())


## Adds the three workbench spots to the scene's interactables when the shed things become available, and takes them away if
## they are not (a new game state). Called from _update_nearby.
func _sync_shed_spots() -> void:
	var want := shed_things_available()
	if want == _shed_spots_on:
		return
	_shed_spots_on = want
	_bench.visible = want
	_bench_shape.set_deferred("disabled", not want)
	if want:
		for spot in SHED_SPOTS:
			interactables.append({"id": spot.id, "pos": spot.pos, "label": spot.label, "action": spot.id})
	else:
		interactables = interactables.filter(func(item): return not String(item.get("id", "")).begins_with("shed_"))


## Puts the old watering can back on its shelf (the can leaves the inventory). The flag is written first.
func _return_can() -> void:
	var world: Dictionary = SaveSystem.state.world_state
	if world.get("shed_can_returned", false) == true:
		return
	world["shed_can_returned"] = true
	SaveSystem.remove_item("watering_can")
	SaveSystem.save_game()
	HudEvents.notification_requested.emit("Returned: " + String(UiData.item("watering_can").get("name", "Old watering can")))
	var finished := _grant_shed_reward()
	MissionTracker.update()
	await scene_dialogue.say("Oliver", SHED_LINES.can)
	if finished:
		await _talk(SHED_DONE_TALK)
	elif ShedStranger.tell_due():
		await scene_dialogue.say("Oliver", ["Now home, before it is quite dark."])


## A talk of the two of them: [[speaker, line, ...], ...].
func _talk(parts: Array) -> void:
	scripted = true
	scene_dialogue.conversation(parts)
	for part in parts:
		await scene_dialogue.say(part[0], part.slice(1))
	scripted = false


## One of the three things on the workbench: "journal", "photo" or "flower". The first look writes the flag, discovers the
## evidence and shows it; later looks show it again and change nothing.
func _look_in_shed(kind: String) -> void:
	if _shed_busy or not shed_things_available():
		return
	var spot := {}
	for entry in SHED_SPOTS:
		if entry.id == "shed_" + kind:
			spot = entry
	if spot.is_empty():
		return
	_shed_busy = true
	if not shed_things_open():
		await scene_dialogue.say("Oliver", [SHED_DARK])
		_shed_busy = false
		return
	var world: Dictionary = SaveSystem.state.world_state
	var first: bool = world.get(spot.flag, false) != true
	world[spot.flag] = true
	if kind == "journal":
		_evidence_call("discover_evidence", SHED_JOURNAL_ID)
	elif kind == "photo":
		_evidence_call("discover_evidence", SHED_PHOTO_ID)
	SaveSystem.save_game()
	if kind == "journal":
		HudEvents.item_view_requested.emit(SHED_JOURNAL_ITEM)
		await _viewer_closed()
	elif kind == "photo" and HudEvents.has_signal("photo_view_requested"):
		HudEvents.emit_signal("photo_view_requested", SHED_PHOTO_ID)
		await _viewer_closed()
	if first:
		await _talk(SHED_LINES[kind])
		var finished := _grant_shed_reward()  # after his words, so the notices do not come first
		MissionTracker.update()
		if finished:
			await _talk(SHED_DONE_TALK)
	else:
		MissionTracker.update()
		await scene_dialogue.say("Oliver", [SHED_AGAIN[kind]])
	_shed_busy = false


## The evidence API of the save (part of the evidence system). Called by name so this scene still loads where it is missing.
func _evidence_call(method: String, id: String) -> void:
	if SaveSystem.has_method(method):
		SaveSystem.call(method, id)
	elif method == "discover_evidence" and GameData.clues.has(id):
		SaveSystem.add_clue(id)


## Waits for a viewer opened through HudEvents to close (a screen holds HudEvents.screen_open while it is up).
func _viewer_closed() -> void:
	await get_tree().process_frame
	while HudEvents.screen_open and is_inside_tree():
		await get_tree().process_frame


## When the can is back and the other three have been looked at, the reward is granted once: recipe_garden_tonic is written
## first, then the seed packet, then the notices. Returns true when it was granted now.
func _grant_shed_reward() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	if world.get("recipe_garden_tonic", false) == true:
		return false
	for flag in ["shed_can_returned", "shed_journal_read", "shed_photo_seen", "shed_flower_seen"]:
		if world.get(flag, false) != true:
			return false
	world["recipe_garden_tonic"] = true
	SaveSystem.add_item("seed_packet_old")
	SaveSystem.save_game()
	HudEvents.notification_requested.emit("Added to your inventory: " + String(UiData.item("seed_packet_old").get("name", "Old seed packet")))
	HudEvents.notification_requested.emit("Recipe found: garden tonic")
	return true
