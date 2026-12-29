class_name ScenePeople
extends Node
## The people of a scene (data/people.json): each is drawn (a stand-in figure until their art exists), has solid feet
## (Amelia's own feet collision, so she walks round them, not through them), and is added to the host's interactables, so
## E talks to them. Talking counts as meeting the character and sets the person's flag, both
## through talked_to() below, which the scene's own talk handling calls. Every location scene adds one (exterior_home).

const DATA_PATH := "res://data/people.json"
## How tall a stand-in figure is drawn, unscaled (PlaceholderPerson: body, head and a little above).
const PLACEHOLDER_HEIGHT := 78.0
## The player's picture height at scale 1 (her walk frames are 667 pixels tall).
const PLAYER_FRAME_HEIGHT := 667.0

var _host: Node2D
## The figures drawn, by character id.
var figures := {}
## Each figure's solid feet, by character id: a body in the group "figures" at the figure's feet, moved with it.
var feet := {}
## The townsfolk who walk about their scene, one controller each.
var _wanderers: Array = []
## The talkable items and entries of the people with lines_when, by character id.
var _items := {}
var _defs := {}
## Every talkable item by character id, so it follows its person when they walk about.
var _places := {}
var _names: NameTags


func _init(host: Node2D) -> void:
	_host = host


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	_names = NameTags.new(_host)
	_host.add_child(_names)
	for person in data.people:
		if person.scene != _host.SCENE_ID or not _present(person):
			continue
		var spot := Vector2(person.pos[0], person.pos[1])
		if person.get("look", "placeholder") == "sprite":
			var sprite := NpcSprite.new()
			sprite.sheet_base = person.sprite
			# "height" is against Oliver's (1.0), so a person is the same size in every scene.
			sprite.figure_height = _host.PLAYER_SCALE * PlayerCharacter.HEIGHT * float(person.get("height", 1.0))
			sprite.name = "Person_" + person.id
			sprite.position = spot
			_host.add_figure(sprite)
			_names.add_name(sprite, person.name, sprite.figure_height)
			figures[person.id] = sprite
			_add_feet(person.id, spot)
			if person.get("wander", 0) > 0:
				var pause: Array = person.get("pause", [NpcWander.PAUSE_MIN, NpcWander.PAUSE_MAX])
				var wanderer := NpcWander.new(sprite, _host, float(person.wander), hash(person.id),
						Vector2(float(pause[0]), float(pause[1])), float(person.get("speed", NpcWander.SPEED)))
				wanderer.feet = feet[person.id]
				_wanderers.append(wanderer)
		elif person.get("look", "placeholder") == "placeholder":
			var figure := PlaceholderPerson.new(person.name, Color(person.colour))
			figure.name = "Person_" + person.id
			figure.position = spot
			# A little shorter than Amelia, whatever scale this scene draws her at.
			var height: float = PLAYER_FRAME_HEIGHT * _host.PLAYER_SCALE * 0.95
			figure.scale = Vector2.ONE * (height / PLACEHOLDER_HEIGHT)
			_host.add_figure(figure)
			figures[person.id] = figure
			_add_feet(person.id, spot)
		else:
			# The scene draws this one itself (look: none), after this: a figure named after the person gets their name when it is there.
			_name_own_figure.call_deferred(person)
		# Ambient people are drawn only: nothing to talk to.
		if person.get("ambient", false) and not person.get("talkable", false):
			continue
		var item := {"id": person.id, "pos": spot, "label": person.label, "lines": person.lines, "character": person.id,
			"speaker": person.get("speaker", "")}
		if person.has("flag"):
			item["flag"] = person.flag
		# Optional: an action the scene handles itself (_do_action), with the words of a conversation between two speakers.
		for key in ["action", "talk", "talk_again"]:
			if person.has(key):
				item[key] = person[key]
		# Optional: words said instead of "lines" on later talks of the same visit; and wait for the dialogue to close
		# before the missions and objective are updated (the flag itself is still written at once, so it is saved).
		if person.has("reminder_lines"):
			item["reminder_lines"] = person.reminder_lines
		if person.get("update_after_dialogue", false):
			item["update_after_dialogue"] = true
			item["scene_ref"] = _host
		# Optional: lines_when, a list of {if, lines, flag, also, notice, speaker}. The first entry that holds (and whose
		# flag is not yet set) is said instead of "lines"; refresh() keeps the item on the right entry.
		if person.has("lines_when"):
			item["scene_ref"] = _host
			_items[person.id] = item
			_defs[person.id] = person
			_apply(item, person)
		_places[person.id] = item
		_host.interactables.append(item)


func _name_own_figure(person: Dictionary) -> void:
	var own := _host.find_child("Person_" + person.id, true, false) as Node2D
	if own != null:
		_names.add_name(own, person.name, _host.PLAYER_SCALE * PlayerCharacter.HEIGHT * float(person.get("height", 1.0)))


## Re-chooses what each person with lines_when says, from the flags as they are now.
func refresh() -> void:
	for id in _items:
		_apply(_items[id], _defs[id])


## Whether one lines_when entry can be said now: its "if" holds and its one-shot flag is not yet set.
static func entry_open(entry: Dictionary) -> bool:
	if entry.has("flag") and SaveSystem.state.world_state.get(entry.flag, false) == true:
		return false
	return holds(entry.get("if", []))


## A condition, or a list of them that must all hold. A leading "!" negates one (MissionTracker conditions otherwise).
static func holds(condition) -> bool:
	if condition is Array:
		for part in condition:
			if not holds(part):
				return false
		return true
	var text := str(condition)
	if text == "":
		return true
	if text.begins_with("!"):
		return not MissionTracker.condition_met(text.substr(1))
	return MissionTracker.condition_met(text)


## Puts the person's chosen words, speaker, flags and notice on their interactable (the item the scene talks to).
func _apply(item: Dictionary, person: Dictionary) -> void:
	var chosen := {}
	for entry in person.lines_when:
		if entry_open(entry):
			chosen = entry
			break
	item["lines"] = chosen.get("lines", person.lines)
	item["speaker"] = chosen.get("speaker", person.get("speaker", ""))
	# A chosen entry waits for its dialogue to close before the notice and the missions (the base words keep the person's own setting).
	item["update_after_dialogue"] = not chosen.is_empty() or person.get("update_after_dialogue", false)
	var source: Dictionary = chosen if not chosen.is_empty() else person
	for key in ["flag", "also", "notice"]:
		if source.has(key):
			item[key] = source[key]
		else:
			item.erase(key)


## Solid feet for a person standing at spot, the size of Amelia's at this scene's scale. A body of its own beside the
## figure (not inside it), so the figure's drawing scale does not change it; it is in the group "figures", which keeps
## it when the room's walk mask is applied again.
func _add_feet(id: String, spot: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Feet_" + id
	body.position = spot
	body.add_to_group("figures")
	body.add_child(CharacterSprite.feet_collider(_host.PLAYER_SCALE))
	_host.add_child(body)
	feet[id] = body


func _process(delta: float) -> void:
	for wanderer in _wanderers:
		wanderer.step(delta)
	if not _items.is_empty():
		refresh()
	# A person who walks about can still be talked to where they stand now.
	for id in _places:
		if figures.has(id) and _places[id].pos != figures[id].position:
			_places[id]["pos"] = figures[id].position


## Whether the person is here now: show_if holds (or there is none) and hide_if does not.
func _present(person: Dictionary) -> bool:
	if person.has("show_if") and not MissionTracker.condition_met(person.show_if):
		return false
	if person.has("hide_if") and MissionTracker.condition_met(person.hide_if):
		return false
	return true


## Remembers talking to an interactable: its flag, if it has one (and each flag in "also"), and meeting its character, then
## updates the missions. A lines_when entry may also carry a "notice", shown once its flag is first set, after the dialogue.
static func talked_to(item: Dictionary) -> void:
	var world: Dictionary = SaveSystem.state.world_state
	var first_time: bool = not (item.has("flag") and world.get(item.flag, false) == true)
	var notice: String = str(item.get("notice", "")) if first_time and item.has("flag") else ""
	if item.has("flag"):
		world[item.flag] = true
	for extra in item.get("also", []):
		world[extra] = true
	if item.has("also") or notice != "":
		# Derived flags (the favours done, the memories heard) and a save, at once; the notices wait for the dialogue.
		if ResourceLoader.exists("res://scripts/favours.gd"):
			load("res://scripts/favours.gd").sync()
		SaveSystem.save_game()
	# The words just said were item.lines; from now on (this visit) a short reminder is said instead.
	if item.has("reminder_lines"):
		item["lines"] = item.reminder_lines
	var host = item.get("scene_ref")
	if first_time and item.get("update_after_dialogue", false) and is_instance_valid(host) and host.scene_dialogue.is_open:
		await host.scene_dialogue.closed
	if notice != "":
		HudEvents.notification_requested.emit(notice)
	if item.has("character") and GameData.characters.has(item.character):
		MissionTracker.note_talked_to(item.character)
	else:
		MissionTracker.update()
