extends Node2D
## The Living Garden (EV-MQ-010, docs/FULL_GAME_BUILD_PLAN.md section 7). A phase node of the Woodland scenes W09, W14, W15, W17, W18 and
## W19, attached by the "scripts" key of their data (no class_name; load it by path).
##
## Five plants from Arthur's list grow in the woods; Amelia can also raise any of them at the Community Garden (scripts/memory_tray.gd).
## Having the item is what counts, however it was come by, and nothing ever uses a plant up. With all five, the pressing stand by the rose
## arch (W19) opens EV-PZ-005, and then the hiding place behind the arch gives the letter EV-CL-008.
## The plants, the stand and the hiding place are drawn in code (placeholder art, no new files).

const Puzzle = preload("res://scripts/puzzle.gd")
const UiData = preload("res://scripts/ui/ui_data.gd")

const MISSION := "EV-MQ-010"
const PUZZLE_ID := "EV-PZ-005"
const CLUE := "EV-CL-008"
const DONE := "memory_plants_done"
const RECESS := "garden_recess_opened"
const STAND_SEEN := "herbarium_seen"
const PLANTS := ["plant_hearthroot", "plant_twinheart", "plant_emberveil", "plant_clearwort", "plant_lanternlily"]

## Things to pick up: the scene, where Oliver stands, where it grows, the item and what is said. "late" things can still be taken after
## the mission; the plants only while it is on.
const PICKUPS := {
	"W09_twinheart": {"in": "W09", "pos": Vector2(505, 520), "art": Vector2(474, 550), "item": "plant_twinheart", "label": "Heart-shaped leaves",
		"lines": [["Amelia", "Every leaf is a pair, like two halves of a heart. This is Arthur's twinheart."]]},
	"W14_hearthroot": {"in": "W14", "pos": Vector2(884, 580), "art": Vector2(842, 604), "item": "plant_hearthroot", "label": "Root by the old hearth",
		"lines": [["Oliver", "It has put its roots right under the hearth stones, as if it wanted the warmth."],
			["Amelia", "Hearthroot. It has the name for it."]]},
	"W14_machete": {"in": "W14", "pos": Vector2(985, 735), "art": Vector2(946, 742), "item": "machete", "label": "Machete", "late": true,
		"lines": [["Oliver", "A machete, left leaning by the table. That would go through the worst of the thorns."]]},
	"W15_lanternlily": {"in": "W15", "pos": Vector2(758, 428), "art": Vector2(714, 410), "item": "plant_lanternlily", "label": "Pale lily in the circle",
		"lines": [["Amelia", "A lantern lily. Look at the shape of it, like a lamp somebody left lit."]]},
	"W17_emberveil": {"in": "W17", "pos": Vector2(764, 606), "art": Vector2(806, 578), "item": "plant_emberveil", "label": "Red veil-flowers",
		"lines": [["Oliver", "Red flowers, hanging like a veil over the roots."],
			["Amelia", "Emberveil. They must be older than anything in our garden."]]},
	"W18_clearwort": {"in": "W18", "pos": Vector2(1164, 568), "art": Vector2(1122, 524), "item": "plant_clearwort", "label": "Clear-petalled flower",
		"lines": [["Amelia", "You can see right through the petals. That has to be clearwort."]]},
}

const STAND_ID := "W19_herbarium"
const STAND_POS := Vector2(968, 492)
const STAND_ART := Vector2(896, 456)
const RECESS_ID := "W19_recess"
const RECESS_POS := Vector2(1222, 428)
const RECESS_ART := Vector2(1186, 404)
const LABEL_STAND := "Old pressing stand"
const LABEL_RECESS := "Behind the rose arch"
const NOTICE_ITEM := "Added: "

## Each beat: [speaker, line, line...] parts, one after another.
const BEATS := {
	"all_five": [["Amelia", "That is all five. Arthur's list says they grew together once, past the rose arch."]],
	"stand_early": [["Oliver", "An old pressing stand, with five places in a row. We need all five plants from Arthur's list first."]],
	"stand": [["Oliver", "An old pressing stand, with five places in a row. One for each plant on the list."],
		["Amelia", "He pressed them in the order they bloom. Thaw to the lantern nights."]],
	"stand_done": [["Amelia", "All five, pressed in the order they bloom."]],
	"recess_done": [["Oliver", "Only the empty space behind the stones. We have the letter."]],
}
const RECESS_FOUND := "There is a gap behind the stones, and a letter in it. It is from Silas."
const RECESS_AFTER := "He found her. And he kept it from Arthur."

const RING := Color(0.95, 0.88, 0.65, 0.5)
const PLANT_HEIGHT := 48.0
const STAND_EMPTY := preload("res://assets/environments/woodland/props/pressing_stand.png")
const STAND_FULL := preload("res://assets/environments/woodland/props/pressing_stand_paper.png")
## How wide the stand is drawn, and the foot of the plant on each of its five sheets, from STAND_ART.
const STAND_WIDE := 122.0
const SHEETS := [Vector2(-39, -47), Vector2(-19, -45.5), Vector2(1, -44.5), Vector2(21, -43), Vector2(41, -41.5)]
const HOLLOW_ART := preload("res://assets/environments/woodland/props/wall_hollow.png")
const HOLLOW_WIDE := 66.0
## Held here for good: a picture that is let go after _draw() shows as a white box.
const PLANT_ART := {
	"plant_hearthroot": preload("res://assets/environments/woodland/props/plant_hearthroot.png"),
	"plant_twinheart": preload("res://assets/environments/woodland/props/plant_twinheart.png"),
	"plant_emberveil": preload("res://assets/environments/woodland/props/plant_emberveil.png"),
	"plant_clearwort": preload("res://assets/environments/woodland/props/plant_clearwort.png"),
	"plant_lanternlily": preload("res://assets/environments/woodland/props/plant_lanternlily.png"),
}
const EDGE := Color(0.10, 0.12, 0.06, 0.75)
const WOOD := Color(0.36, 0.26, 0.17)
const WOOD_LIGHT := Color(0.52, 0.39, 0.25)
const PAPER := Color(0.84, 0.78, 0.63)

var scene
var _timer := 0.0
var _drawn := ""
var _shown: Array = []
var _solved_seen := false


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	_heal()
	_tick()


## Every line, label and notice the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	var out: Array = [LABEL_STAND, LABEL_RECESS, NOTICE_ITEM, RECESS_FOUND, RECESS_AFTER]
	out.append_array(letter())
	for id in PICKUPS:
		out.append(PICKUPS[id].label)
		for part in PICKUPS[id].lines:
			out.append_array(part)
	for beat in BEATS:
		for part in BEATS[beat]:
			out.append_array(part)
	return out


## The letter as the evidence record has it.
static func letter() -> Array:
	return GameData.evidence.get(CLUE, {}).get("facts", [])


# ---------------------------------------------------------------- state (shared with memory_tray.gd)

static func _flag(id: String) -> bool:
	return SaveSystem.state.world_state.get(id, false) == true


static func has_item(item_id: String) -> bool:
	return int(SaveSystem.state.inventory.get(item_id, 0)) > 0


static func is_active() -> bool:
	return MissionTracker.active_mission() == MISSION


static func is_started() -> bool:
	return is_active() or SaveSystem.state.completed_missions.has(MISSION)


## The plants still to find, in the order Amelia raises them.
static func missing() -> Array:
	return PLANTS.filter(func(plant): return not has_item(plant))


## Marks the five plants as found, once, whichever way the last one came. True when it was marked now.
static func mark_plants() -> bool:
	if not is_active() or _flag(DONE) or not missing().is_empty():
		return false
	SaveSystem.state.world_state[DONE] = true
	SaveSystem.save_game()
	return true


## Gives one thing with its notice. True when it was the last of the five plants.
static func grant(item_id: String) -> bool:
	SaveSystem.add_item(item_id)
	SaveSystem.save_game()
	HudEvents.notification_requested.emit(NOTICE_ITEM + String(UiData.item(item_id).get("name", item_id)))
	var last := mark_plants()
	MissionTracker.update()
	return last


func _can_take(id: String) -> bool:
	var pickup: Dictionary = PICKUPS[id]
	if pickup.in != scene.woodland_id or has_item(pickup.item):
		return false
	return is_started() if pickup.get("late", false) else is_active()


# ---------------------------------------------------------------- frame

func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.15:
		_timer = 0.0
		_tick()


## The scene rebuilds its list of interactables, so everything is looked up by id each time.
func _tick() -> void:
	if mark_plants():
		MissionTracker.update()
	_shown.clear()
	for id in PICKUPS:
		var wanted := _can_take(id)
		if wanted:
			_shown.append(id)
		_place(id, wanted, PICKUPS[id].pos, PICKUPS[id].label)
	if scene.woodland_id == "W19":
		# The puzzle screen records a solve by itself; the mission follows it here.
		var solved: bool = Puzzle.solved(PUZZLE_ID)
		if solved and not _solved_seen:
			_progress()
		_solved_seen = solved
		_place(STAND_ID, is_started(), STAND_POS, LABEL_STAND)
		_place(RECESS_ID, is_started() and solved, RECESS_POS, LABEL_RECESS)
	var now := "%s %s %s %s %s" % [_shown, is_started(), _solved_seen, _flag(DONE), _flag(RECESS)]
	if now != _drawn:
		_drawn = now
		queue_redraw()


## Adds or removes one of this node's own interactables.
func _place(id: String, wanted: bool, pos: Vector2, label: String) -> void:
	var item: Dictionary = scene._item_by_id(id)
	if not wanted:
		scene.interactables.erase(item)
	elif item.is_empty():
		scene.interactables.append({"id": id, "pos": pos, "label": label, "action": "garden:" + id})


## A click anywhere on the stand walks to it (it is wider than the scene's own click area).
func click_target(point: Vector2):
	if scene.woodland_id == "W19" and is_started() and Rect2(STAND_ART + Vector2(-60, -70), Vector2(120, 74)).has_point(point):
		return STAND_POS
	return null


# ---------------------------------------------------------------- what is done

## Returns what happened, or "" for an action that is not this node's.
func act(action: String) -> String:
	if not action.begins_with("garden:"):
		return ""
	var id := action.trim_prefix("garden:")
	if PICKUPS.has(id):
		return _take(id)
	match id:
		STAND_ID: return _use_stand()
		RECESS_ID: return _use_recess()
	return ""


func _take(id: String) -> String:
	if not _can_take(id):
		return "nothing"
	var last := grant(PICKUPS[id].item)
	_tick.call_deferred()
	_say(PICKUPS[id].lines + (BEATS.all_five if last else []))
	return "taken"


func _use_stand() -> String:
	if Puzzle.solved(PUZZLE_ID):
		_say(BEATS.stand_done)
		return "done"
	if not missing().is_empty():
		_say(BEATS.stand_early)
		return "early"
	if not _flag(STAND_SEEN):
		SaveSystem.state.world_state[STAND_SEEN] = true
		SaveSystem.save_game()
		_show_stand()
		return "first"
	HudEvents.puzzle_requested.emit(PUZZLE_ID)
	return "puzzle"


## The first time they talk about the stand, and then the puzzle opens.
func _show_stand() -> void:
	await _say(BEATS.stand)
	HudEvents.puzzle_requested.emit(PUZZLE_ID)


func _use_recess() -> String:
	if not Puzzle.solved(PUZZLE_ID):
		return "nothing"
	if _flag(RECESS):
		_say(BEATS.recess_done)
		return "done"
	_open_recess()
	_say([["Oliver", RECESS_FOUND] + letter(), ["Amelia", RECESS_AFTER]])
	return "opened"


## The flag first; the clue has its own record, and _heal() adds it when a save is missing it.
func _open_recess() -> void:
	SaveSystem.state.world_state[RECESS] = true
	SaveSystem.save_game()
	SaveSystem.add_clue(CLUE)
	_progress()


func _heal() -> void:
	if _flag(RECESS) and not SaveSystem.state.collected_clues.has(CLUE):
		_open_recess()


func _progress() -> void:
	SaveSystem.save_game()
	MissionTracker.update()
	_tick.call_deferred()


## Speaker after speaker. The scene is scripted meanwhile, so nothing else can start talking over it.
func _say(parts: Array) -> void:
	scene.scripted = true
	scene.scene_dialogue.conversation(parts)
	for part in parts:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false


# ---------------------------------------------------------------- drawing (placeholders, over the picture and under Oliver)

func _draw() -> void:
	for id in _shown:
		var at: Vector2 = PICKUPS[id].art
		if PICKUPS[id].item == "machete":
			_draw_machete(at)
		else:
			draw_plant(self, PICKUPS[id].item, at, 1.3)
		draw_arc(at + Vector2(0, -14), 27.0, 0.0, TAU, 40, RING, 2.0, true)
	if scene.woodland_id != "W19" or not is_started():
		return
	if _solved_seen:
		_draw_recess()
	_draw_stand()


## One of the five plants, growing up from its foot: PLANT_HEIGHT pixels high at size 1 (pictures cut by tools/cut_props.gd).
static func draw_plant(on: CanvasItem, plant: String, foot: Vector2, size: float) -> void:
	var texture: Texture2D = PLANT_ART[plant]
	var high := PLANT_HEIGHT * size
	var wide := high * texture.get_width() / texture.get_height()
	on.draw_set_transform(foot)
	_blob(on, Vector2.ZERO, Vector2(wide * 0.45, high * 0.1), Color(0, 0, 0, 0.35), false)
	on.draw_texture_rect(texture, Rect2(-wide / 2.0, 0.07 * high - high, wide, high), false)
	on.draw_set_transform(Vector2.ZERO)


static func _shape(on: CanvasItem, points: Array, color: Color) -> void:
	var outline := PackedVector2Array(points)
	on.draw_colored_polygon(outline, color)
	outline.append(outline[0])
	on.draw_polyline(outline, EDGE, 1.0, true)


static func _blob(on: CanvasItem, middle: Vector2, reach: Vector2, color: Color, edged := true) -> void:
	var points := []
	for i in 16:
		points.append(middle + Vector2.from_angle(TAU * i / 16.0) * reach)
	if edged:
		_shape(on, points, color)
	else:
		on.draw_colored_polygon(PackedVector2Array(points), color)


func _draw_machete(at: Vector2) -> void:
	draw_set_transform(at, deg_to_rad(-62))
	_blob(self, Vector2(8, 4), Vector2(34, 4), Color(0, 0, 0, 0.3), false)
	_shape(self, [Vector2(-8, -3), Vector2(30, -6), Vector2(42, -3), Vector2(36, 4), Vector2(-8, 3)], Color(0.62, 0.65, 0.66))
	draw_line(Vector2(-6, 2), Vector2(35, 3), Color(0.86, 0.88, 0.88), 1.4, true)
	_shape(self, [Vector2(-24, -3), Vector2(-8, -3.4), Vector2(-8, 3.4), Vector2(-24, 4)], WOOD)
	draw_set_transform(Vector2.ZERO)


## A slanted board on two legs with five places in a row: empty, or each with a sheet and its plant.
func _draw_stand() -> void:
	draw_set_transform(STAND_ART)
	_blob(self, Vector2(0, -2), Vector2(60, 9), Color(0, 0, 0, 0.38), false)
	draw_set_transform(Vector2.ZERO)
	var texture: Texture2D = STAND_FULL if _solved_seen else STAND_EMPTY
	var high := STAND_WIDE * texture.get_height() / texture.get_width()
	draw_texture_rect(texture, Rect2(STAND_ART + Vector2(-STAND_WIDE / 2.0, 3.0 - high), Vector2(STAND_WIDE, high)), false)
	if _solved_seen:
		var order: Array = Puzzle.definition(PUZZLE_ID).get("answer", [])
		for i in mini(order.size(), 5):
			draw_plant(self, "plant_" + str(order[i]), STAND_ART + SHEETS[i], 0.5)
	if is_active() and not _solved_seen and missing().is_empty():
		draw_arc(STAND_ART + Vector2(0, -44), 46.0, 0.0, TAU, 48, RING, 2.0, true)


## The gap that opened between the stones at the foot of the arch, with the letter in it until it is taken.
func _draw_recess() -> void:
	var high := HOLLOW_WIDE * HOLLOW_ART.get_height() / HOLLOW_ART.get_width()
	draw_texture_rect(HOLLOW_ART, Rect2(RECESS_ART + Vector2(-HOLLOW_WIDE / 2.0, 24.0 - high), Vector2(HOLLOW_WIDE, high)), false)
	if not _flag(RECESS):
		draw_set_transform(RECESS_ART)
		_shape(self, [Vector2(-5, -1), Vector2(5, -5), Vector2(8, 2), Vector2(-2, 6)], PAPER)
		draw_line(Vector2(-4, -1), Vector2(2, 1), EDGE, 1.0, true)
		draw_line(Vector2(5, -4), Vector2(2, 1), EDGE, 1.0, true)
		draw_set_transform(Vector2.ZERO)
	if is_active() and not _flag(RECESS):
		draw_arc(RECESS_ART + Vector2(0, -3), 38.0, 0.0, TAU, 40, RING, 2.0, true)
