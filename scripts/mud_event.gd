extends Node
## "Something in the Mud" (EV-EVT-010), a child of the Community Garden scene (no class_name; load it by path).
##
## It fires once, the first time the player walks onto the path verge in front of the shed, and only after A Garden of Our Own
## has started (garden_quest_given) and Henry has told the player about the shed (henry_shed_told). Time is not frozen: Oliver
## says one line (the camera drifts a little toward the shed, nothing stops) and three things start to glint, each its own
## interaction: the footprints, the strip of fabric with a folded paper, and the symbol carved in a tree. Inspecting one says
## its line and adds its clue (EV-CL-001/002/003) once; looking again repeats the line and adds nothing. After HINT_SECONDS
## without progress Oliver points at the carved branch (Amelia is not in this scene) and the glint of what is left grows.
## When all three are seen mud_event_done is set. Everything is in world_state and comes back when the scene is entered again:
## mud_started (the event has fired), mud_seen (Array of "footprints", "fabric", "tree"), mud_event_done.
##
## Art: when the event starts, the three things appear in the painted clearing as sprites (assets/environments/garden/
## mud_footprints.png on the ground, fabric_paper.png and carved_tree.png as props sorted with the player), each with a code
## Glint over it for the highlight. Coordinates are picture pixels of community_garden.webp.

const GLINT := preload("res://scripts/glint.gd")
const HINT_SECONDS := 90.0
## The mud verge in front of the shed doors that starts the event (picture pixels).
const ZONE := Rect2(1110, 304, 220, 64)
## The three things: clue card, foot point for the interaction, the glint point, the sprite (texture, scale, anchor: the
## centre for the ground sprite, the base of the picture for a prop), the prompt and Oliver's line.
const THINGS := [
	{"id": "footprints", "clue": "EV-CL-001", "pos": Vector2(1108, 456), "glint": Vector2(1150, 420), "label": "Look at the footprints",
		"texture": "res://assets/environments/garden/mud_footprints.png", "scale": 0.8, "ground": true, "anchor": Vector2(1155, 405),
		"line": "Human-sized prints, deep and fresh. They lead away from the maintained path, and where the ground turns to leaf litter they simply stop. I cannot see a path there at all."},
	{"id": "fabric", "clue": "EV-CL-002", "pos": Vector2(1066, 352), "glint": Vector2(1060, 305), "label": "Look at the torn cloth",
		"texture": "res://assets/environments/garden/fabric_paper.png", "scale": 0.367, "ground": true, "anchor": Vector2(1060, 297),
		"line": "A strip of cloth snagged on a root, with a damp folded paper tucked inside. The edge has a stitched, repeating trim, and there is a symbol on the paper I do not know."},
	{"id": "tree", "clue": "EV-CL-003", "pos": Vector2(1380, 352), "glint": Vector2(1440, 335), "label": "Look at the carved tree",
		"texture": "res://assets/environments/garden/carved_tree.png", "scale": 0.45, "ground": false, "anchor": Vector2(1440, 382),
		"line": "The same marker as on the paper, cut into the bark. It may repeat along a route, tree after tree. Someone meant this to be followed."},
]
## The optional fourth spot (canon: an unusual scent). Not one of THINGS: it adds no clue, is never needed for mud_event_done, and is
## inspectable with or without Coco. Flag mud_scent_seen is written on the first look.
const SCENT := {"id": "scent", "pos": Vector2(1250, 340), "label": "Smell the air",
	"line": "There is a scent on the air here, an earthy sweetness, like crushed flowers in cold air. Nothing in this garden smells like that.",
	"coco_line": "Coco has her nose raised at the same spot, and she will not leave it alone."}
const START_LINES := [
	{"text": "Hold on. The mud here is churned up, and the path edge has been walked on, carefully.", "tense": "unease"},
	"Something has been through here. Let me look around the shed.",
]
const DONE_LINES := [
	"Footprints, a scrap of cloth and a symbol in the bark. Someone uses this path, and I would like to know who.",
	"I will tell Amelia when I am home. For now, the shed.",
]
## What Oliver says when the player is stuck, by what is left to find (the carved branch first).
const HINTS := {
	"tree": "Wait. There is something carved into the bark of that tree, back along the path. Worth a closer look.",
	"fabric": "Something pale is caught on a root near the shed wall. I should take a closer look.",
	"footprints": "The mud at the edge of the path is deeper than it should be. Let me look at it properly.",
}
const HINT_ORDER := ["tree", "fabric", "footprints"]
const GLINT_BRIGHT_SCALE := 1.8
const CAMERA_DRIFT := Vector2(-18, -14)

var _host: Node2D
var _glints := {}
var _busy := false
## Seconds without progress since the event started or the last thing was found.
var idle := 0.0
## Ticks (msec) until which the shed stays quiet after the intro.
var quiet_until := 0
var _hint_given := false


func _init(host: Node2D) -> void:
	_host = host
	name = "MudEvent"


func _ready() -> void:
	if _world().get("mud_started", false) == true:
		_show_things()


func _world() -> Dictionary:
	return SaveSystem.state.world_state


func seen() -> Array:
	if not _world().has("mud_seen"):
		_world()["mud_seen"] = []
	return _world()["mud_seen"]


func started() -> bool:
	return _world().get("mud_started", false) == true


func done() -> bool:
	return _world().get("mud_event_done", false) == true


## The event may fire: the quest has started, Henry has told the player, and it has not fired before.
func eligible() -> bool:
	var world := _world()
	return world.get("garden_quest_given", false) == true and world.get("henry_shed_told", false) == true \
		and not started() and not done()


func _blocked() -> bool:
	return _busy or _host.scripted or _host.transitioning or _host.scene_dialogue.is_open or HudEvents.screen_open


func _physics_process(delta: float) -> void:
	if _blocked():
		return
	if eligible():
		if ZONE.has_point(_host.player.position):
			_begin()
		return
	if started() and not done():
		idle += delta
		if idle >= HINT_SECONDS and not _hint_given:
			_hint()


## The first approach: written down first, then Oliver's line and the glints. Nothing is frozen.
func _begin() -> void:
	_busy = true
	_world()["mud_started"] = true
	SaveSystem.save_game()
	idle = 0.0
	_hint_given = false
	_show_things()
	_drift_camera()
	# Coco, when she is with him, stops and sniffs the verge (she keeps animating; the dialogue does not wait for her).
	var lines: Array = START_LINES.duplicate()
	var coco: Node = _host.get_node_or_null("CocoFollower")
	if coco != null and coco.has_method("present") and coco.present():
		coco.sniff(6.0)
		lines.insert(1, "Coco has her nose down in the verge, sniffing at the mud. She has found something too.")
	await _host.scene_dialogue.say("Oliver", lines)
	# A click-walk to the shed carries on after this: the shed stays quiet for a moment so no second line stacks on this one.
	quiet_until = Time.get_ticks_msec() + 3500
	_busy = false


## A small drift of the camera toward the shed and back: the only thing that "pauses" for the event.
func _drift_camera() -> void:
	if _host.camera == null:
		return
	var tween := create_tween()
	tween.tween_property(_host.camera, "offset", CAMERA_DRIFT, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(_host.camera, "offset", Vector2.ZERO, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Gives each thing an interaction (they stay after the event is done, so the clues can be looked at again) and a glint while
## it is still to be found.
func _show_things() -> void:
	for thing in THINGS:
		var has_item := false
		for item in _host.interactables:
			if item.get("id", "") == "mud_" + String(thing.id):
				has_item = true
		if not has_item:
			_host.interactables.append({"id": "mud_" + String(thing.id), "pos": thing.pos, "label": thing.label, "action": "mud_" + String(thing.id)})
		if not seen().has(thing.id) and not _glints.has(thing.id):
			var glint := GLINT.new()
			glint.name = "Glint_" + String(thing.id)
			glint.position = thing.glint
			_host.add_child(glint)
			_glints[thing.id] = glint
		_show_sprite(thing)
	var has_scent := false
	for item in _host.interactables:
		if item.get("id", "") == "mud_scent":
			has_scent = true
	if not has_scent:
		_host.interactables.append({"id": "mud_scent", "pos": SCENT.pos, "label": SCENT.label, "action": "mud_scent"})


## The picture of one thing, once. The footprints lie on the ground (above the backdrop, under everyone); the others stand in
## the sorted group by their base, so Oliver walks in front of or behind them.
func _show_sprite(thing: Dictionary) -> void:
	var node_name := "MudSprite_" + String(thing.id)
	if _host.has_node(node_name):
		return
	var texture: Texture2D = load(String(thing.texture))
	if texture == null:
		return
	var sprite := Sprite2D.new()
	sprite.name = node_name
	sprite.texture = texture
	sprite.scale = Vector2.ONE * float(thing.scale)
	sprite.modulate.a = 0.0
	if thing.ground:
		sprite.position = thing.anchor
		sprite.z_index = -9
		_host.add_child(sprite)
	else:
		sprite.centered = false
		sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
		sprite.position = thing.anchor
		_host.add_figure(sprite)
	create_tween().tween_property(sprite, "modulate:a", 1.0, 0.8)


## E on one of the three (the scene's _do_action passes "mud_<id>"). The first look records it and adds the clue; later looks
## repeat the line only.
func inspect(thing_id: String) -> void:
	if _busy or not started():
		return
	if thing_id == SCENT.id:
		await _inspect_scent()
		return
	var thing := {}
	for entry in THINGS:
		if entry.id == thing_id:
			thing = entry
	if thing.is_empty():
		return
	_busy = true
	var first := not seen().has(thing_id)
	if first:
		seen().append(thing_id)
		idle = 0.0
		_hint_given = false
		if _glints.has(thing_id):
			_glints[thing_id].queue_free()
			_glints.erase(thing_id)
		for other in _glints.values():
			other.scale = Vector2.ONE
		SaveSystem.add_clue(String(thing.clue))
	var finished := first and seen().size() >= THINGS.size()
	if finished:
		_world()["mud_event_done"] = true
	SaveSystem.save_game()
	MissionTracker.update()
	await _host.scene_dialogue.say("Oliver", [thing.line])
	if finished:
		await _host.scene_dialogue.say("Oliver", DONE_LINES)
	_busy = false


## The scent: optional, no clue, no effect on the hint timer, the glints or mud_event_done. Coco's line only when she is with him.
func _inspect_scent() -> void:
	_busy = true
	_world()["mud_scent_seen"] = true
	SaveSystem.save_game()
	var lines: Array = [SCENT.line]
	var coco: Node = _host.get_node_or_null("CocoFollower")
	if coco != null and coco.has_method("present") and coco.present():
		coco.sniff(4.0)
		lines.append(SCENT.coco_line)
	await _host.scene_dialogue.say("Oliver", lines)
	_busy = false


## After HINT_SECONDS without progress: Oliver notes what is left, and its glint grows.
func _hint() -> void:
	_hint_given = true
	var target := ""
	for id in HINT_ORDER:
		if not seen().has(id):
			target = id
			break
	if target == "":
		return
	if _glints.has(target):
		_glints[target].scale = Vector2.ONE * GLINT_BRIGHT_SCALE
	_busy = true
	await _host.scene_dialogue.say("Oliver", [HINTS[target]])
	_busy = false
