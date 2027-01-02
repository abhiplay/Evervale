extends Node2D
## The marks over the heads of the people Oliver has to talk to (no class_name; load it by path). exterior_home.gd adds one to every scene.
##   Gold: somebody the story's objective is about. The objective step says who ("talk" in data/missions.json): {person id: condition}; the
##     mark stays until the condition holds, or, when it is empty, as long as the step is on. "amelia" is Amelia, wherever she is at home.
##   Blue: somebody with a side quest to give, or the next word of one that is on (side_quests.gd puts "side" on them).
## When what is wanted is behind a door of this scene (the step's "destination", data/destinations.json), the mark hangs over that door instead, and
## an arrow lies on the floor before it (exit_arrows.gd): gold for the story, blue for a side quest.
## A mark follows its person, floats over their name, and is not drawn while somebody talks.

const GOLD := Color("#ffd76a")
const BLUE := Color("#9fd6ff")
const INK := Color(0.12, 0.08, 0.05, 0.92)
## On the screen (960 x 540): the size of the mark, its height over the name, and how far it bobs.
const RADIUS := 14.0
const ABOVE := 10.0
const BOB := 5.0
## The mark over a door hangs this many of his heights above its step.
const DOOR_UP := 1.02
const REFRESH := 0.4

## Who is marked now: person id -> {"at": where the mark is, "colour"}.
var marks := {}
var _host: Node2D
var _time := 0.0
## The doors to go in by now: [{"scene": the scene behind it, "rect": its strip, "colour"}].
var doors: Array[Dictionary] = []
var _wait := 0.0
static var _places := {}


func _init(host: Node2D = null) -> void:
	_host = host
	name = "TalkMarks"
	z_index = 61


func _process(delta: float) -> void:
	_time += delta
	marks = {}
	_wait -= delta
	if _wait <= 0.0:
		_wait = REFRESH
		doors = doors_wanted(_host)
	for door in doors:
		_mark_door(door)
	var talk: Dictionary = MissionTracker.current_step().get("talk", {})
	for id in talk:
		if talk[id] == "" or not MissionTracker.condition_met(talk[id]):
			_mark(id, GOLD)
	for item in _host.interactables:
		if item.has("side") and item.has("character") and not marks.has(item.character):
			_mark(item.character, BLUE)
	visible = not (_host.scripted or _host.transitioning or _host.scene_dialogue.is_open or HudEvents.screen_open)
	queue_redraw()


## The doors of this scene that the story's objective, or the next step of a side quest that is on, is behind.
static func doors_wanted(host: Node2D) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if host.get("EXITS") == null:
		return found
	if _places.is_empty():
		_places = JSON.parse_string(FileAccess.get_file_as_string(DestinationMarker.DESTINATIONS_DATA))
	var wanted := [[MissionTracker.current_step(), GOLD]]
	for id in MissionTracker.active_side():
		wanted.append([MissionTracker.side_step(id), BLUE])
	for entry in wanted:
		var place: Dictionary = _places.get(str(entry[0].get("destination", "")), {})
		if place.is_empty() or host.SCENE_ID in place.get("reached_in", []):
			continue
		var behind: String = place.get("via", {}).get(host.SCENE_ID, place.get("exit_scene", ""))
		for exit in host.EXITS:
			if behind != "" and exit.scene == behind and not found.any(func(door): return door.scene == behind):
				found.append({"scene": behind, "rect": exit.rect, "colour": entry[1]})
	return found


func _mark_door(door: Dictionary) -> void:
	var pixel := 1.0 / maxf(_host.camera.zoom.y, 0.001)
	var rect: Rect2 = door.rect
	var tall: float = PlayerCharacter.HEIGHT * _host.PLAYER_SCALE
	marks["door:" + String(door.scene).get_file().get_basename()] = {"at": Vector2(rect.get_center().x, rect.position.y - tall * DOOR_UP - BOB * sin(_time * 2.8) * pixel), "colour": door.colour}


func _mark(id: String, colour: Color) -> void:
	var figure := _figure(id)
	if figure == null:
		return
	var pixel := 1.0 / maxf(_host.camera.zoom.y, 0.001)
	var names := _host.get_node_or_null("NameTags") as NameTags
	var height: float = names.tags[figure].height if names != null and names.tags.has(figure) else CharacterSprite.FIGURE_HEIGHT * _host.PLAYER_SCALE
	var up := height + (NameTags.ROOM + RADIUS + ABOVE + BOB * sin(_time * 2.8)) * pixel
	marks[id] = {"at": figure.global_position - _host.global_position - Vector2(0, up), "colour": colour}


func _figure(id: String) -> Node2D:
	if id == "amelia":
		for child in ["AmeliaAtHome", "AmeliaExplores"]:
			var node := _host.get_node_or_null(child)
			if node != null and node.figure != null and node.figure.is_visible_in_tree():
				return node.figure
		return null
	var person := _host.find_child("Person_" + id, true, false) as Node2D
	return person if person != null and person.is_visible_in_tree() else null


func _draw() -> void:
	var pixel := 1.0 / maxf(_host.camera.zoom.y, 0.001)
	for id in marks:
		draw_set_transform(marks[id].at, 0.0, Vector2.ONE * pixel)
		var colour: Color = marks[id].colour
		draw_colored_polygon(PackedVector2Array([Vector2(-6, RADIUS - 2), Vector2(6, RADIUS - 2), Vector2(0, RADIUS + 7)]), colour)
		draw_circle(Vector2.ZERO, RADIUS + 1.5, colour)
		draw_circle(Vector2.ZERO, RADIUS - 1.0, INK)
		draw_colored_polygon(PackedVector2Array([Vector2(-3.2, -9), Vector2(3.2, -9), Vector2(1.8, 2.5), Vector2(-1.8, 2.5)]), colour)
		draw_circle(Vector2(0, 6.6), 2.5, colour)
