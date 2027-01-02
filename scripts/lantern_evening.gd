extends Node2D
## Lantern evening in the Town square (EV-MQ-011 step 8, docs/FULL_GAME_BUILD_PLAN.md section 9). A child of the square
## (town_square.gd), present from the promise in the old garden until the ending has been seen (no class_name; load it by path).
##
## Arriving plays CS-016 once. The flag is written first, so a save made while they talk goes on to the way home. The night and the
## lanterns stay until the ending, so the square does not turn back to day if Oliver looks in again.
## The lanterns are drawn in code (placeholder art); the daughter has her own picture. The night is "NightTint", the name DialogueStage looks for.

const PACT := "evflag_094_new_pact"
const DONE := "lantern_evening_done"

const SHE := "The daughter"
## At the edge of the square, clear of the flower box, the bench and the way out.
const SHE_STANDS := Vector2(885, 668)
const SAYS := [
	["Elder Ashby", "Lanterns at every door this autumn, and the names said out loud. The way it used to be."],
	["Rose", "I know your face. I can't think from where... I will, though."],
	["Amelia", {"text": "She's home.", "emotion": "smile", "voice": "amelia_shes_home"}],
]
## The professor comes too, if he has told them the truth: what is said then, before Amelia's last words, and where he stands.
const SILAS := "res://assets/characters/npcs/silas_wren"
const SILAS_STANDS := Vector2(800, 704)
const SILAS_SAYS := [
	["Silas", {"text": "I nearly didn't come. I kept my promise to you, and it was the wrong one to keep. I am sorry.", "emotion": "sad", "voice": "silas_i_am_sorry"}],
	[SHE, "You were the only one who knew where I was. And you never came without a book."],
	["Silas", {"text": "Arthur should have heard it from me.", "emotion": "worried"}],
	[SHE, "Then say his name tonight, with all the others. Say it loudly."],
]
## A standing lantern: this high on the picture, its foot on the spot, its glass this far above it.
const LANTERN_ART := preload("res://assets/environments/woodland/props/lantern_lit.png")
const LANTERN_HIGH := 58.0
const GLASS := Vector2(0, -32)
const NIGHT := Color(0.56, 0.53, 0.78)
## Lanterns on the pavement beside the four doors (the noticeboard stands before the left side of the café's).
const LANTERNS := [Vector2(288, 482), Vector2(380, 482), Vector2(698, 482), Vector2(846, 486), Vector2(920, 486),
	Vector2(1262, 494), Vector2(1362, 494)]

var scene
var woman: Sprite2D
var _lights: Node2D


## True from the promise until the ending.
static func is_on() -> bool:
	var world: Dictionary = SaveSystem.state.world_state
	return world.get(PACT, false) == true and world.get("ending_seen", false) != true


## Every line and name the player can read here (tests/reveal_rule_test.gd).
static func all_text() -> Array:
	return [SHE, SAYS, SILAS_SAYS]


static func silas_comes() -> bool:
	return SaveSystem.state.world_state.get("silas_confessed", false) == true


static func says() -> Array:
	return SAYS.slice(0, -1) + SILAS_SAYS + SAYS.slice(-1) if silas_comes() else SAYS


func _init(owner_scene = null) -> void:
	scene = owner_scene
	name = "LanternEvening"


func _ready() -> void:
	if scene == null:
		scene = get_parent()
	set_physics_process(is_on())
	if not is_on():
		return
	var night := CanvasModulate.new()
	night.name = "NightTint"
	night.color = NIGHT
	scene.add_child(night)
	woman = Sprite2D.new()
	woman.texture = load("res://assets/characters/hooded_woman/standing_unhooded.png")
	# The feet are on row 640 of the picture's 667.
	woman.offset = Vector2(0, -307.5)
	woman.scale = Vector2.ONE * scene.PLAYER_SCALE * PlayerCharacter.SIZE * 1.04
	woman.position = SHE_STANDS
	scene.add_figure(woman)
	if silas_comes():
		var silas := NpcSprite.new()
		silas.name = "SilasAtTheLanterns"
		silas.sheet_base = SILAS
		silas.figure_height = scene.PLAYER_SCALE * PlayerCharacter.HEIGHT
		silas.position = SILAS_STANDS
		scene.add_figure(silas)
		silas.face(SHE_STANDS - SILAS_STANDS)
	for spot in LANTERNS:
		var lantern := Node2D.new()
		lantern.position = spot
		lantern.draw.connect(_draw_lantern.bind(lantern))
		scene.add_figure(lantern)
	_lights = Node2D.new()
	_lights.z_index = 40
	_lights.material = CanvasItemMaterial.new()
	_lights.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(_lights)
	var light := _light()
	for spot in LANTERNS:
		var glow := Sprite2D.new()
		glow.texture = light
		glow.position = spot + GLASS
		glow.use_parent_material = true
		_lights.add_child(glow)


## The talk starts as soon as the scene is free (the square's own notices and talks go first).
func _physics_process(_delta: float) -> void:
	if SaveSystem.state.world_state.get(DONE, false) == true:
		set_physics_process(false)
	elif not (scene.scripted or scene.transitioning or scene.scene_dialogue.is_open or HudEvents.screen_open):
		set_physics_process(false)
		_play()


func _play() -> void:
	scene.scripted = true
	SaveSystem.state.world_state[DONE] = true
	if not SaveSystem.state.cutscenes_viewed.has("CS-016"):
		SaveSystem.state.cutscenes_viewed.append("CS-016")
	SaveSystem.save_game()
	var parts := says()
	scene.scene_dialogue.conversation(parts)
	for part in parts:
		await scene.scene_dialogue.say(part[0], part.slice(1))
	scene.scripted = false
	# "Go home" is shown once the talk is over.
	MissionTracker.update()


# ---------------------------------------------------------------- drawing

func _light() -> GradientTexture2D:
	var light := GradientTexture2D.new()
	light.gradient = Gradient.new()
	light.gradient.offsets = PackedFloat32Array([0.0, 0.1, 0.4, 1.0])
	light.gradient.colors = PackedColorArray([Color(1.0, 0.85, 0.5, 0.9), Color(1.0, 0.7, 0.32, 0.5), Color(0.8, 0.48, 0.18, 0.2), Color(0.5, 0.25, 0.05, 0.0)])
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 170
	light.height = 170
	return light


func _draw_lantern(on: Node2D) -> void:
	var wide := LANTERN_HIGH * LANTERN_ART.get_width() / LANTERN_ART.get_height()
	# Made up for the night, which dims it like everything else.
	on.draw_texture_rect(LANTERN_ART, Rect2(-wide / 2.0, 3.0 - LANTERN_HIGH, wide, LANTERN_HIGH), false, Color(1.5, 1.4, 1.15))
