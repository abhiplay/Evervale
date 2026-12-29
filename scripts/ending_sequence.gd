extends Node2D
## The ending at the cottage (EV-MQ-011 step 9, CS-017, docs/FULL_GAME_BUILD_PLAN.md section 9). A child of the cottage front
## (exterior_home.gd), added only after lantern evening and before the ending has been seen (no class_name; load it by path).
##
## It plays by itself: the evening, the daughter under the tree, a tall shape that fades, the last line. Then the flags and
## the save, and the title screen opens on its Credits page. Left half-way, it plays again from the start on the next visit.
## Everything is drawn in code (placeholder art), except Amelia, Coco and the daughter, who have theirs.

const TITLE := "res://scenes/StartScreen.tscn"
## The title screen opens the panel named here, once (start_screen.gd).
const PANEL_META := "evervale_open_panel"

const SHE := "The daughter"
const EVENING := ["Evening at the cottage. Amelia sets a flower beside Oliver.", "Under the old tree by the lane, the daughter sits with her hood down."]
const SHAPE := ["Behind her, for a moment, something tall stands among the trunks. When Oliver looks again, there is only the tree."]
const LAST := ["Some things are forgotten because they are gone. Others are forgotten because they are waiting."]

const NIGHT := Color(0.52, 0.5, 0.76)
const SHE_SITS := Vector2(1342, 716)
const SHAPE_STANDS := Vector2(1508, 640)
const AMELIA_STANDS := Vector2(850, 505)
const COCO_SITS := Vector2(892, 512)
const SHAPE_STAYS := 0.9
const SHAPE_FADES := 1.5
## How far to the right of Oliver the view looks, so everyone is in it.
const LOOK_ASIDE := 400.0

## Tests set this, so that the title screen is asked for but not opened. requested is what was asked for.
static var dry_run := false
static var requested := ""

var scene
var woman: Sprite2D
var shape: Node2D


## True when the ending is to be played here.
static func is_due() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return world.get("lantern_evening_done", false) == true and world.get("ending_seen", false) != true


## Every line and name the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [SHE, EVENING, SHAPE, LAST]


func _init(owner_scene = null) -> void:
	scene = owner_scene
	name = "EndingSequence"


func _ready() -> void:
	if scene == null:
		scene = get_parent()
	if not is_due():
		return
	scene.scripted = true
	# Oliver is by the steps with Amelia, whichever way he came in.
	scene.player.position = scene.SPAWN_DEFAULT
	# The view holds the two of them at one side, and her and the shape at the other.
	if scene.get("camera") is FitCamera:
		scene.camera.follow_offset.x += LOOK_ASIDE
	var night := CanvasModulate.new()
	night.name = "NightTint"
	night.color = NIGHT
	scene.add_child(night)
	shape = Node2D.new()
	shape.position = SHAPE_STANDS
	shape.modulate.a = 0.0
	shape.draw.connect(_draw_shape)
	scene.add_figure(shape)
	woman = Sprite2D.new()
	woman.texture = load("res://assets/characters/hooded_woman/seated_unhooded.png")
	# The feet are on row 640 of the picture's 667.
	woman.offset = Vector2(0, -307.5)
	woman.scale = Vector2.ONE * scene.PLAYER_SCALE * PlayerCharacter.SIZE * 1.04
	woman.position = SHE_SITS
	scene.add_figure(woman)
	_add_amelia_and_coco()
	_play()


func _add_amelia_and_coco() -> void:
	var amelia := CharacterSprite.new()
	amelia.animations_path = PlayerCharacter.COMPANION_ANIMATIONS
	amelia.character_scale = scene.PLAYER_SCALE * PlayerCharacter.COMPANION_SIZE
	amelia.position = AMELIA_STANDS
	scene.add_figure(amelia)
	var coco := Sprite2D.new()
	coco.texture = load("res://assets/characters/coco_walk/coco_idle_south.png")
	coco.scale = Vector2.ONE * 0.26 * (scene.PLAYER_SCALE / 0.16)
	coco.offset = Vector2(0, -80)
	coco.position = COCO_SITS
	scene.add_figure(coco)


func _play() -> void:
	await get_tree().create_timer(1.2).timeout
	scene.scene_dialogue.story_moment()
	await scene.scene_dialogue.say("", EVENING)
	# The talk covers the picture, so the shape is seen between two talks. The stage of the talk stays up in a scripted scene
	# unless it is changing (SceneDialogue._follow_stage); Oliver stays where he is either way.
	scene.transitioning = true
	while scene.scene_dialogue.stage.visible:
		await get_tree().process_frame
	var sight := create_tween()
	sight.tween_property(shape, "modulate:a", 1.0, 0.5)
	sight.tween_interval(SHAPE_STAYS)
	sight.tween_property(shape, "modulate:a", 0.0, SHAPE_FADES)
	await sight.finished
	scene.transitioning = false
	scene.scene_dialogue.story_moment()
	await scene.scene_dialogue.say("", SHAPE)
	await scene.scene_dialogue.say("", LAST)
	_finish()


## The flags and the save come first; the credits follow.
func _finish() -> void:
	var state: Dictionary = SaveSystem.state
	state.world_state["ending_seen"] = true
	state.world_state["game_completed"] = true
	if not state.cutscenes_viewed.has("CS-017"):
		state.cutscenes_viewed.append("CS-017")
	SaveSystem.save_game()
	MissionTracker.update()
	Engine.set_meta(PANEL_META, "credits")
	requested = TITLE
	scene.transitioning = true
	var dark := create_tween()
	dark.tween_property(scene.fade, "modulate:a", 1.0, 1.0)
	await dark.finished
	if not dry_run:
		get_tree().change_scene_to_file(TITLE)


# ---------------------------------------------------------------- drawing (placeholders)

func _draw_shape() -> void:
	shape.draw_colored_polygon(PackedVector2Array([Vector2(-26, 0), Vector2(-20, -190), Vector2(-9, -236), Vector2(9, -236), Vector2(20, -190), Vector2(26, 0)]), Color(0.05, 0.04, 0.09, 0.85))
