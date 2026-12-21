extends Node
## The three wildflower patches of A Garden of Our Own (EV-MQ-002), for the Forest scene. Added by forest.gd with one line.
## While the step is on (henry_shed_told set, garden_flowers_done not) each patch not yet picked has a Glint and an
## interaction: E picks one kind (bluebell, daisy, lavender), which goes in the inventory and in world_state.garden_flowers.
## When all three are picked garden_flowers_done is set. A picked patch is gone for good (the state is the saved list).
##
## ART: each patch is a sprite (assets/environments/garden/flower_patch_<kind>.png while growing, ..._picked.png after picking), put
## over the wildflowers painted into forest.webp and sorted with the player; the Glint still marks the unpicked ones. The
## patches sit where the painted flowers are AND where the walkable ground (data/forest_collision.json) reaches them: the
## painted patches nearest the entrance at (500,830), (660,760) and (1120,700) are inside the solid trees, so they are not used.

const GLINT := preload("res://scripts/glint.gd")
## id: the world_state / inventory item; pos: the point the player must be within INTERACT_RADIUS of (a foot point).
const PATCHES := [
	{"id": "wildflower_bluebell", "pos": Vector2(560, 405), "label": "Pick the bluebells", "kind": "bluebells", "art": "bluebell"},
	{"id": "wildflower_daisy", "pos": Vector2(1030, 352), "label": "Pick the meadow daisies", "kind": "meadow daisies", "art": "daisy"},
	{"id": "wildflower_lavender", "pos": Vector2(480, 348), "label": "Pick the wild lavender", "kind": "wild lavender", "art": "lavender"},
]

## The patches in each Woodland scene (data/woodland, W01 to W03): one kind per scene, on walkable ground at the path edge, in
## sight of the entrance road. Same ids as PATCHES, so the picked list and the quest are shared with the old Forest scene.
const WOODLAND_PATCHES := {
	"W01": [{"id": "wildflower_bluebell", "pos": Vector2(1040, 500), "label": "Pick the bluebells", "kind": "bluebells", "art": "bluebell"}],
	"W02": [{"id": "wildflower_daisy", "pos": Vector2(1250, 385), "label": "Pick the meadow daisies", "kind": "meadow daisies", "art": "daisy"}],
	"W03": [{"id": "wildflower_lavender", "pos": Vector2(1000, 520), "label": "Pick the wild lavender", "kind": "wild lavender", "art": "lavender"}],
}

var _host: Node2D
## The patches this scene shows (PATCHES in the Forest, a WOODLAND_PATCHES entry in a Woodland scene).
var _patches: Array = PATCHES
## The glint of each patch still to pick, by item id.
var _glints := {}
var _busy := false
## The patch sprite of each patch, by item id, and the state ("growing" or "picked") it shows now.
var _sprites := {}
var _sprite_state := {}
const ART_DIR := "res://assets/environments/garden/"
## The 174 px sprites are drawn at this scale so a patch is about 70 px wide on the 1672 px painting.
const ART_SCALE := 0.42


func _init(host: Node2D, patches: Array = []) -> void:
	_host = host
	if not patches.is_empty():
		_patches = patches
	name = "ForestFlowers"


func _ready() -> void:
	refresh()


## True while the flowers can be picked: Henry has told the player about the shed and the three are not all picked.
func active() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return world.get("henry_shed_told", false) == true and world.get("garden_flowers_done", false) != true


func picked() -> Array:
	var world: Dictionary = SaveSystem.state.world_state
	if not world.has("garden_flowers"):
		world["garden_flowers"] = []
	return world["garden_flowers"]


## Puts a glint and an interaction on each patch that can be picked now, and takes away the rest.
func refresh() -> void:
	for patch in _patches:
		var wanted: bool = active() and not picked().has(patch.id)
		var has_glint := _glints.has(patch.id)
		if wanted and not has_glint:
			var glint := GLINT.new()
			glint.name = "Glint_" + String(patch.id)
			glint.position = patch.pos + Vector2(0, -14)
			_host.add_child(glint)
			_glints[patch.id] = glint
			_host.interactables.append({"id": patch.id, "pos": patch.pos, "label": patch.label, "flower": true})
		elif not wanted and has_glint:
			_glints[patch.id].queue_free()
			_glints.erase(patch.id)
			_remove_interactable(patch.id)
		_update_sprite(patch)


func _remove_interactable(id: String) -> void:
	for i in range(_host.interactables.size() - 1, -1, -1):
		if _host.interactables[i].get("id", "") == id and _host.interactables[i].get("flower", false):
			_host.interactables.remove_at(i)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if _host.transitioning or _host.scripted or _host.scene_dialogue.is_open or HudEvents.screen_open:
		return
	var near: Dictionary = _host.nearby
	if near.get("flower", false) != true:
		return
	get_viewport().set_input_as_handled()
	pick(String(near.id))


## Picks a patch: records it before giving anything, then the item, a notice and, with the third kind, the done flag.
func pick(item_id: String) -> bool:
	if _busy or not active() or picked().has(item_id):
		return false
	var patch := {}
	for entry in _patches:
		if entry.id == item_id:
			patch = entry
	if patch.is_empty():
		return false
	_busy = true
	picked().append(item_id)
	var all_done := picked().size() >= PATCHES.size()
	if all_done:
		SaveSystem.state.world_state["garden_flowers_done"] = true
	SaveSystem.add_item(item_id)
	SaveSystem.save_game()
	var item_name := String(UiData.item(item_id).get("name", patch.kind))
	HudEvents.notification_requested.emit("Picked: %s (%d of %d)" % [item_name, picked().size(), PATCHES.size()])
	refresh()
	MissionTracker.update()
	if all_done:
		HudEvents.notification_requested.emit("That is all three kinds. Amelia will love them.")
	_busy = false
	return true


## The patch's picture: growing while it can still be picked (or before the quest reaches the Forest, once Henry has spoken),
## picked afterwards. Nothing is added until the quest is on or the patch has been picked.
func _update_sprite(patch: Dictionary) -> void:
	var id := String(patch.id)
	var world: Dictionary = SaveSystem.state.world_state
	var is_picked := picked().has(id)
	if not is_picked and world.get("henry_shed_told", false) != true:
		return
	var state := "picked" if is_picked else "growing"
	if _sprite_state.get(id, "") == state:
		return
	var path := ART_DIR + "flower_patch_%s%s.png" % [patch.art, "_picked" if is_picked else ""]
	if not ResourceLoader.exists(path):
		return
	var texture: Texture2D = load(path)
	var sprite: Sprite2D = _sprites.get(id)
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Patch_" + id
		sprite.scale = Vector2.ONE * ART_SCALE
		sprite.position = patch.pos
		_host.add_figure(sprite)  # sorted with the player by its foot point
		_sprites[id] = sprite
	sprite.texture = texture
	# The foot point is the bottom of the visible patch, so the player in front of it draws over it.
	sprite.offset = Vector2(0, -texture.get_height() * 0.38)
	_sprite_state[id] = state
