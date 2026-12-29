class_name TownSquare
extends "res://scripts/exterior_home.gd"
## The Town square: the town courtyard in front of the bookshop, the café and the florist.
## The square is laid out in scenes/TownSquare.tscn, so it can be seen and edited in the 2D tab: the picture, the street
## props (nodes marked "furniture"), the solids (StaticBody2D nodes) and the spawn and exit markers. The shop doors walk
## into their shops. Henry (until First Steps is done; then he is in his café) and Rose are here (data/people.json), the
## Town banner is one of the street props, and the kerb at the bottom goes back to the world map. Talking to a resident
## is remembered (MissionTracker), so meeting Henry completes First Steps.

func _init() -> void:
	IMAGE_SIZE = Vector2(1671, 941)
	PLAYER_SCALE = PlayerCharacter.scale_for(108)
	SPAWN_DEFAULT = Vector2(760, 640)
	SPAWNS = {
		"from_map": Vector2(760, 640),
		"from_bookstore": Vector2(333, 500),
		"from_cafe": Vector2(652, 500),
		"from_florist": Vector2(881, 505),
	}
	# The shop doors: walking into one goes inside. The Evervale Emporium's door is not open yet (see _ready).
	EXITS = [
		{"rect": Rect2(300, 466, 66, 16), "scene": "res://scenes/Bookstore.tscn", "spawn": "from_town"},
		{"rect": Rect2(622, 466, 58, 16), "scene": "res://scenes/Cafe.tscn", "spawn": "from_town"},
		{"rect": Rect2(862, 470, 38, 16), "scene": "res://scenes/Florist.tscn", "spawn": "from_town"},
	]
	GATE_RECT = Rect2(680, 700, 140, 45)
	HAS_DOOR = false
	MAP_PLACE = "town_square"
	SCENE_ID = "town_square"


func _ready() -> void:
	# Henry and Rose come from data/people.json (ScenePeople, added by super()); the noticeboard is the square's own.
	super()
	# Henry's tip about the old shed (A Garden of Our Own): the "Map pin added" notice when he has told them.
	add_child(load("res://scripts/henry_shed_pin.gd").new())
	interactables.append({"id": "noticeboard", "pos": Vector2(565, 560), "label": "Noticeboard", "lines": [
		"Lantern Festival is on next month. Volunteers are needed for the stalls.",
		"A lost cat poster, a bake sale and an old photo of the river."]})
	# The Evervale Emporium (the grocery store) is on the right of the square. Its door is not built yet, so it says so.
	interactables.append({"id": "emporium_door", "pos": Vector2(1312, 505), "label": "Evervale Emporium", "lines": [
		"The Evervale Emporium is still being stocked. Its doors open soon."]})

	# A Name from the Past (EV-MQ-004): the resident favours, the completion reward and the noticeboard's rumours. Each node is
	# a no-op until the mission is on, and is skipped when its script does not exist yet.
	for script_path in ["res://scripts/favours.gd", "res://scripts/name_from_past.gd", "res://scripts/rumour_board.gd"]:
		if ResourceLoader.exists(script_path):
			add_child(load(script_path).new())

	if load("res://scripts/lantern_evening.gd").is_on():
		add_child(load("res://scripts/lantern_evening.gd").new(self)) # lantern evening (EV-MQ-011), until the ending
	if ResourceLoader.exists("res://scripts/ambient_events.gd"):
		add_child(load("res://scripts/ambient_events.gd").new(self)) # the optional small events
	SaveSystem.state.current_location = "town_square"
	if not ("town_square" in SaveSystem.state.discovered_locations):
		SaveSystem.state.discovered_locations.append("town_square")
	SaveSystem.save_game()


## The noticeboard's rumour board (EV-MQ-004) is an "action" interactable while that mission is on (see rumour_board.gd).
func _do_action(action: String) -> void:
	var board := get_node_or_null("RumourBoard")
	if action == "noticeboard" and board != null:
		board.read()


## The street props are in the scene. Each one is moved into the group sorted with the character, by its base line, and
## gets a soft shadow on the pavement under that base.
func _build_ground() -> void:
	super._build_ground()
	var props: Array = []
	for child in get_children():
		if child.has_meta("furniture"):
			props.append(child)
	for prop in props:
		var base: Vector2 = prop.position
		remove_child(prop)
		_depth_root.add_child(prop)
		var shadow := Sprite2D.new()
		shadow.texture = _shadow_texture()
		shadow.scale = Vector2(prop.texture.get_width() * 0.9 / shadow.texture.get_width(), 0.4)
		shadow.position = base
		shadow.modulate = Color(0, 0, 0, 0.45)
		shadow.z_index = -1
		_depth_root.add_child(shadow)

