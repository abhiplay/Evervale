extends Node2D
## The cutting tray in the Community Garden (EV-MQ-010, docs/FULL_GAME_BUILD_PLAN.md section 7): the other way to every plant on Arthur's list.
## While The Living Garden is on and Oliver holds the list, each use gives the first plant that is still missing. There is no waiting.
## A child of the garden scene (no class_name; load it by path). What the plants are and when all five count is in living_garden.gd.

const Garden = preload("res://scripts/living_garden.gd")

const TRAY_ID := "cutting_tray"
const ACTION := "tray:cutting"
const LABEL := "Cutting tray"
const LIST := "specimen_list"
const POS := Vector2(1138, 420)
const ART := Vector2(1212, 404)

const LINE_CUTTING := "From Arthur's notes I can coax a cutting of this one."
const LINE_LAST := "And that makes five. They grew together once, past the rose arch."

var scene
var _timer := 0.0
var _drawn := ""


func _init(owner_scene = null) -> void:
	scene = owner_scene


func _ready() -> void:
	z_index = -9
	if scene == null:
		scene = get_parent()
	_tick()


static func all_text() -> Array:
	return [LABEL, LINE_CUTTING, LINE_LAST]


static func is_on() -> bool:
	return Garden.is_active() and Garden.has_item(LIST) and not Garden.missing().is_empty()


func _physics_process(delta: float) -> void:
	_timer += delta
	if _timer >= 0.15:
		_timer = 0.0
		_tick()


## The scene may replace its list of interactables, so the tray is looked up by id each time.
func _tick() -> void:
	if Garden.mark_plants():
		MissionTracker.update()
	var there: Array = scene.interactables.filter(func(item): return item.get("id", "") == TRAY_ID)
	if is_on() and there.is_empty():
		scene.interactables.append({"id": TRAY_ID, "pos": POS, "label": LABEL, "action": ACTION})
	elif not is_on() and not there.is_empty():
		scene.interactables.erase(there[0])
	var now := "%s %s" % [Garden.is_active(), Garden.missing()]
	if now != _drawn:
		_drawn = now
		queue_redraw()


## A click anywhere on the tray walks to it (it is wider than the scene's own click area).
func click_target(point: Vector2):
	return POS if is_on() and Rect2(ART + Vector2(-50, -24), Vector2(100, 40)).has_point(point) else null


## Returns what happened, or "" for an action that is not the tray's.
func act(action: String) -> String:
	if action != ACTION:
		return ""
	if not is_on():
		return "nothing"
	var last := Garden.grant(Garden.missing()[0])
	_tick()
	_say([LINE_CUTTING] + ([LINE_LAST] if last else []))
	return "last" if last else "grown"


func _say(lines: Array) -> void:
	scene.scripted = true
	await scene.scene_dialogue.say("Amelia", lines)
	scene.scripted = false


## A shallow wooden tray of soil with a young plant for each one still to raise (placeholder art).
func _draw() -> void:
	if not Garden.is_active() or not Garden.has_item(LIST):
		return
	draw_set_transform(ART)
	Garden._blob(self, Vector2(0, 14), Vector2(52, 7), Color(0, 0, 0, 0.35), false)
	Garden._shape(self, [Vector2(-42, -12), Vector2(42, -12), Vector2(48, 8), Vector2(-48, 8)], Garden.WOOD)
	Garden._shape(self, [Vector2(-37, -9), Vector2(37, -9), Vector2(42, 4), Vector2(-42, 4)], Color(0.17, 0.11, 0.07))
	Garden._shape(self, [Vector2(-48, 8), Vector2(48, 8), Vector2(48, 15), Vector2(-48, 15)], Garden.WOOD_LIGHT.darkened(0.2))
	draw_set_transform(Vector2.ZERO)
	var missing: Array = Garden.missing()
	for i in Garden.PLANTS.size():
		if Garden.PLANTS[i] in missing:
			Garden.draw_plant(self, Garden.PLANTS[i], ART + Vector2((i - 2) * 16.0, 1), 0.55)
	if is_on():
		draw_arc(ART + Vector2(0, -4), 54.0, 0.0, TAU, 48, Garden.RING, 2.0, true)
