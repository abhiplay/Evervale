extends Node2D
## Evervale, the town map. Oliver walks only the roads, trails and bridges painted on it. The roads are a graph
## (RoadGraph, data/road_graph.json): a click or tap on a road finds the shortest walk there along open roads, and he walks
## it, turning at the junctions as the roads do. A new click on the way replaces the walk with a new shortest route from
## where he stands. Only the roads are clickable: not the buildings, the names or the forest. A place is entered only at its
## gate (the entrance marked on the road): when a walk ends there he goes in by himself, with no key to press; walking
## past a gate does not go in. Roads and places can be locked until the story reaches them (data/road_locks.json, "unlock_when" in
## data/locations.json): the walk says "This path is not accessible yet." and a locked place says it is not open. A green
## "!" marks the places the current objective points to. F3 shows the debug view: road nodes and edges, locked roads,
## triggers, the target and the route. Messages and calls due now arrive as the map opens (data/map_events.json).

const MAP_PATH := "res://assets/map/town_map.webp"
const MAP_SIZE := Vector2(1670, 941)
## The cabin's clearing (tools/make_town_map.gd), laid over the forest once the cabin has been found, and where its corner goes.
const CABIN_PATH := "res://assets/map/cabin_found.png"
const CABIN_AT := Vector2(176, 45)
const SPEED := 180.0
## Drawn larger than the room scale would suggest, so he is easy to see with the whole map on screen.
const MAP_CHARACTER_SCALE := 0.13
## How close to a place's gate he counts as standing at it, unless the place's data gives its own "interaction_radius".
const DEFAULT_RADIUS := 32.0
## A message from the map events shows this long, and the next one comes after it.
const EVENT_SECONDS := 2.6

var camera: Camera2D
var zones: Array[Dictionary] = []
var road_graph: RoadGraph
## Oliver.
var player: CharacterBody2D
var sprite: CharacterSprite
## The walk in progress: the points to walk to and the next one, and the road point the click chose. Empty when standing.
var route_points := PackedVector2Array()
var route_index := 0
var target_point := Vector2.ZERO
var has_target := false
## The place whose gate he stands at ("" when none), and the places marked "!" now.
var here := ""
var marked: Array[String] = []
var message_label: Label
var message_time := 0.0
var transitioning := false
var fade: ColorRect
var overlay: MapOverlay
## The ring where the click sends him (map_click_mark.gd).
var click_mark: Node2D
var debug_draw := false
## Map events delivered as the map opened and not yet shown, and the wait before the next.
var pending_events: Array[Dictionary] = []
var event_wait := 0.0


func _ready() -> void:
	_setup_input()
	_build_map()
	load("res://scripts/water_flow.gd").add_to(self, MAP_PATH) # the sea, the lake, the river and the fountain move
	_build_fog()
	_build_zones()
	road_graph = RoadGraph.load_default()
	for warning in road_graph.warnings:
		push_warning("[WorldMap] " + warning)
	_build_navigation_nodes()
	_build_player()
	load("res://scripts/birds.gd").add_to(self, "map") # swallows over the land, gulls over the coast
	_build_camera()
	_build_ui()
	overlay = MapOverlay.new(self)
	add_child(overlay)
	click_mark = load("res://scripts/map_click_mark.gd").new()
	add_child(click_mark)
	# The destination pin of the current objective: shown on the world map only.
	add_child(DestinationMarker.new(self, true))
	add_child(load("res://scripts/evening.gd").new(self)) # night, while he is asked to go home and rest
	player.position = _start_position()
	SaveSystem.note_scene(scene_file_path, "", "world_map")
	MissionTracker.update()
	refresh_markers()
	_check_triggers()
	SaveSystem.save_game()
	_deliver_events()


func _setup_input() -> void:
	var bindings := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"interact": [KEY_E, KEY_ENTER],
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func _build_map() -> void:
	if MapAccess.is_shown(GameData.locations.forest_cabin):
		var clearing := Sprite2D.new()
		clearing.name = "CabinClearing"
		clearing.texture = load(CABIN_PATH)
		clearing.centered = false
		clearing.position = CABIN_AT
		clearing.z_index = -9
		add_child(clearing)
	if has_meta("static_scene"):
		return  # the map picture is a node in the static scene
	var picture := Sprite2D.new()
	picture.texture = load(MAP_PATH)
	picture.centered = false
	picture.z_index = -10
	add_child(picture)


## Two layers of the same soft fog, scrolling at different speeds and directions, over the map.
const FOG_LAYERS := [
	{"velocity": Vector2(10, 4), "alpha": 0.4},
	{"velocity": Vector2(-6, 7), "alpha": 0.25},
]
var fog_layers: Array[Dictionary] = []


func _build_fog() -> void:
	var texture: Texture2D = load("res://assets/map/fog.png")
	for layer in FOG_LAYERS:
		var fog := Sprite2D.new()
		fog.texture = texture
		fog.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		fog.centered = false
		fog.region_enabled = true
		fog.region_rect = Rect2(Vector2.ZERO, MAP_SIZE)
		fog.modulate.a = layer.alpha
		fog.z_index = 7
		add_child(fog)
		fog_layers.append({"node": fog, "velocity": layer.velocity})


func _process(delta: float) -> void:
	for layer in fog_layers:
		var fog: Sprite2D = layer.node
		fog.region_rect.position += layer.velocity * delta
	if message_label.visible:
		message_time -= delta
		if message_time <= 0.0:
			message_label.visible = false
	if event_wait > 0.0:
		event_wait -= delta
		if event_wait <= 0.0:
			_show_next_event()


## A place on the map: its gate (the entrance trigger Oliver stands in to enter) and where its name is drawn.
func _build_zones() -> void:
	for location in GameData.locations.values():
		if location.get("zone") == null or not MapAccess.is_shown(location):
			continue
		zones.append({"id": location.id, "name": location.name, "zone": location.zone, 			"scene": location.get("scene", ""), "spawn": location.get("spawn", "from_map"),
			"unlock_when": location.get("unlock_when", []),
			"label": location.get("label", []),
			"radius": float(location.get("interaction_radius", DEFAULT_RADIUS))})


func _zone_centre(zone: Dictionary) -> Vector2:
	var z: Array = zone.zone
	return Vector2(z[0] + z[2] / 2.0, z[1] + z[3] / 2.0)


## The scene's named containers: RoadNavigation (the road graph's debug view is drawn by the overlay) and LocationTriggers,
## one Marker2D per place at its entrance.
func _build_navigation_nodes() -> void:
	var navigation := Node2D.new()
	navigation.name = "RoadNavigation"
	add_child(navigation)
	var triggers := Node2D.new()
	triggers.name = "LocationTriggers"
	add_child(triggers)
	for zone in zones:
		var marker := Marker2D.new()
		marker.name = "Trigger_" + zone.id
		marker.position = _zone_centre(zone)
		marker.set_meta("display_name", zone.name)
		marker.set_meta("entry_scene", zone.scene)
		marker.set_meta("interaction_radius", zone.radius)
		triggers.add_child(marker)


func _build_player() -> void:
	player = CharacterBody2D.new()
	player.name = "Oliver"
	player.z_index = 5
	sprite = CharacterSprite.new()
	sprite.animations_path = PlayerCharacter.ANIMATIONS
	sprite.character_scale = MAP_CHARACTER_SCALE * PlayerCharacter.SIZE
	player.add_child(sprite)
	add_child(player)


func _build_camera() -> void:
	camera = FitCamera.new(MAP_SIZE)
	add_child(camera)
	camera.make_current()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WorldMapUI"
	add_child(layer)
	message_label = Label.new()
	message_label.position = Vector2(12, 500)
	message_label.visible = false
	message_label.add_theme_font_size_override("font_size", 16)
	layer.add_child(message_label)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.modulate.a = 0.0
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(fade)


## Where Oliver starts: where he stood when the map was left (a saved map position), else the entrance of the place he came
## from, else the first place. Always a point on the roads.
func _start_position() -> Vector2:
	var saved = SaveSystem.state.get("map_position", [])
	var point := Vector2.ZERO
	if saved is Array and saved.size() == 2:
		point = Vector2(saved[0], saved[1])
	else:
		var place := zone_by_id(SaveSystem.state.current_location)
		if place.is_empty():
			place = zones[0]
		point = _zone_centre(place)
	var found := road_graph.locate(point)
	return found.get("point", point)


func _physics_process(delta: float) -> void:
	if transitioning or HudEvents.screen_open:
		sprite.update_movement(Vector2.ZERO)
		return
	_follow_route(delta)
	_check_triggers()


## Walks along the route's points at SPEED, turning at each one, and stops at the last.
func _follow_route(delta: float) -> void:
	if route_index >= route_points.size():
		sprite.update_movement(Vector2.ZERO)
		return
	# SPEED is the speed at Normal; the walking pace setting (HudEvents.walk_multiplier) scales it. The walk goes point to point,
	# so a long step can never skip past a turn or the end.
	var pace := HudEvents.walk_multiplier()
	sprite.speed_scale = pace
	var remaining := SPEED * pace * delta
	var heading := Vector2.ZERO
	while remaining > 0.0 and route_index < route_points.size():
		var next := route_points[route_index]
		var to_next := next - player.position
		var d := to_next.length()
		if d > 0.001:
			heading = to_next / d
		if d <= remaining:
			player.position = next
			remaining -= d
			route_index += 1
		else:
			player.position += heading * remaining
			remaining = 0.0
	if route_index >= route_points.size():
		route_points = PackedVector2Array()
		has_target = false
		click_mark.clear()
		sprite.update_movement(Vector2.ZERO)
		_check_triggers()
		_arrived()
	else:
		sprite.update_movement(heading)


## He has reached the end of a walk: the position is saved, and when it is a place's gate he goes in (no key to press).
func _arrived() -> void:
	_save_position()
	if here != "":
		enter_place(zone_by_id(here))


## True while a walk is in progress.
func is_walking() -> bool:
	return route_index < route_points.size()


## A click or tap on a road walks there. F3 toggles the debug view.
## Nothing else is clickable: not the buildings, not the places' names, not the forest.
func _unhandled_input(event: InputEvent) -> void:
	if transitioning or HudEvents.screen_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		debug_draw = not debug_draw
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		click_at(get_global_mouse_position())


## A click at a point on the map: it walks only when the point is on a road (or a trail or the bridge), within a road's width
## of one. Anywhere else (a building, the forest, the water) only shows a small cross. Returns "ignored" or what walk_to returns.
func click_at(point: Vector2) -> String:
	var nearest := road_graph.locate(point)
	if nearest.is_empty() or nearest.distance > RoadGraph.ON_ROAD:
		click_mark.show_no(point)
		return "ignored"
	var result := walk_to(point)
	if result == "walking":
		click_mark.show_walk(target_point)
	elif result != "here":
		click_mark.show_no(point)
	if result == "here":
		_arrived()  # already standing there: at a gate, that goes in
	return result


## Walks Oliver to the road point nearest the given point along the shortest open route, replacing any walk in progress.
## Returns "walking", "here" (already there), "locked" (that road is not open yet; it says so) or "none" (no route).
func walk_to(point: Vector2) -> String:
	var result := road_graph.route(player.position, point)
	if not result.ok:
		if result.reason == "locked":
			_say(RoadGraph.LOCKED_MESSAGE)
			return "locked"
		return "none"
	target_point = result.target
	has_target = true
	if result.points.size() < 2 or result.length < 1.0:
		route_points = PackedVector2Array()
		route_index = 0
		has_target = false
		return "here"
	route_points = result.points
	route_index = 1
	return "walking"


## Walks to a place's gate (its entrance on the road). He goes in when he arrives. Used by the story and the tests;
## the player walks by clicking the road.
func walk_to_place(place: Dictionary) -> String:
	return walk_to(_zone_centre(place))

func zone_by_id(id: String) -> Dictionary:
	for zone in zones:
		if zone.id == id:
			return zone
	return {}


func is_unlocked(id: String) -> bool:
	return MapAccess.is_unlocked(zone_by_id(id))


## Where the place's name is drawn, over its building: its "label" point in data/locations.json, else just above its gate.
func label_point(zone: Dictionary) -> Vector2:
	if zone.label.size() == 2:
		return Vector2(zone.label[0], zone.label[1])
	return _zone_centre(zone) + Vector2(0, -40)

## Reads which places carry a "!" from the current objective. Called when the map opens.
func refresh_markers() -> void:
	marked = MapAccess.marked_places()


## Notes the gate he stands at (the nearest one within its radius). He goes in when a walk ends on it, not while passing.
func _check_triggers() -> void:
	var standing := ""
	var nearest := INF
	for zone in zones:
		var d := player.position.distance_to(_zone_centre(zone))
		if d <= zone.radius and d < nearest:
			nearest = d
			standing = zone.id
	if standing == here:
		return
	here = standing


## Goes into the place: its scene at its spawn. Returns "went", "locked" (the story has not reached it), "unbuilt" (no scene
## yet) or "busy". The message says why when it does not go.
func enter_place(place: Dictionary) -> String:
	if transitioning:
		return "busy"
	if place.is_empty():
		return "unbuilt"
	if not MapAccess.is_unlocked(place):
		_say("%s is not open to you yet." % place.name)
		return "locked"
	if place.scene == "":
		_say("%s is not built yet." % place.name)
		return "unbuilt"
	transitioning = true
	route_points = PackedVector2Array()
	HudEvents.interaction_changed.emit("")
	SaveSystem.state.current_location = place.id
	SaveSystem.state.pending_spawn = place.spawn
	# Back from the place he appears at its entrance, not where he stood.
	SaveSystem.state.map_position = []
	if not (place.id in SaveSystem.state.discovered_locations):
		SaveSystem.state.discovered_locations.append(place.id)
	SaveSystem.save_game()
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", 1.0, 0.25)
	tween.tween_callback(get_tree().change_scene_to_file.bind(place.scene))
	return "went"


## Remembers where Oliver stands on the map.
func _save_position() -> void:
	SaveSystem.state.map_position = [snappedf(player.position.x, 0.1), snappedf(player.position.y, 0.1)]
	SaveSystem.save_game()


## Messages and calls that are due as the map opens: the first shows now, the rest one after another.
func _deliver_events() -> void:
	pending_events = MapAccess.deliver_map_events()
	_show_next_event()


func _show_next_event() -> void:
	if pending_events.is_empty():
		return
	var event: Dictionary = pending_events.pop_front()
	HudEvents.notification_requested.emit("%s: %s" % [event.get("from", ""), event.get("text", "")])
	event_wait = EVENT_SECONDS


func _say(text: String) -> void:
	message_label.text = text
	message_label.visible = true
	message_time = 2.5


func _exit_tree() -> void:
	HudEvents.interaction_changed.emit("")
	if player != null and not transitioning:
		_save_position()
