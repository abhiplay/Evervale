extends Control
## The title card of a chapter: its number and name over a dark band, once, when the story enters it (no class_name; main_hud.gd adds it). It waits
## for a quiet moment in a scene: no talk, no screen, nothing scripted. It takes no clicks and stops nobody.
## The last one shown is kept in world_state "chapter_shown". The names are in data/hud.json.

const UiData := preload("res://scripts/ui/ui_data.gd")
const Style := preload("res://scripts/ui/title_style.gd")
const NUMBERS := ["", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"]
const SHOWN := "chapter_shown"
const QUIET := 0.9 # seconds of quiet before it comes
const COMES := 0.9
const STAYS := 3.0
const GOES := 1.1
const BAND := 190.0

var showing := false
var _quiet := 0.0
var _number: Label
var _title: Label
var _rule: ColorRect


func _ready() -> void:
	name = "ChapterCard"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	var band := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	gradient.colors = PackedColorArray([Color(0.03, 0.02, 0.03, 0), Color(0.03, 0.02, 0.03, 0.82), Color(0.03, 0.02, 0.03, 0.82), Color(0.03, 0.02, 0.03, 0)])
	var ramp := GradientTexture2D.new()
	ramp.gradient = gradient
	ramp.fill_to = Vector2(0, 1)
	band.texture = ramp
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	band.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	band.offset_top = -BAND / 2.0
	band.offset_bottom = BAND / 2.0
	_number = _words(24, Style.CREAM, -58.0, 34.0)
	_title = _words(44, Style.GOLD_BRIGHT, -24.0, 58.0)
	_rule = ColorRect.new()
	_rule.color = Style.GOLD_DIM
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rule)
	_rule.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_rule.offset_top = 46.0
	_rule.offset_bottom = 48.0


func _words(font_size: int, colour: Color, top: float, high: float) -> Label:
	var label := UiKit.label(font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	label.offset_top = top
	label.offset_bottom = top + high
	return label


## The chapter that has begun and has not had its card, or 0.
static func due() -> int:
	var world: Dictionary = SaveSystem.state.get("world_state", {})
	var now := int(SaveSystem.state.get("current_chapter", 1))
	return now if world.get("opening_stage", "") == "done" and now > int(world.get(SHOWN, 0)) else 0


static func is_quiet(scene: Node) -> bool:
	return scene != null and scene.get("scripted") == false and scene.get("transitioning") == false and not HudEvents.screen_open \
		and not HudEvents.dialogue_stage and scene.get("scene_dialogue") != null and not scene.scene_dialogue.is_open


func _process(delta: float) -> void:
	if showing or due() == 0:
		return
	_quiet = _quiet + delta if is_quiet(get_tree().current_scene) else 0.0
	if _quiet >= QUIET:
		_quiet = 0.0
		show_card(due())


func show_card(chapter: int) -> void:
	showing = true
	SaveSystem.state.world_state[SHOWN] = chapter
	SaveSystem.save_game()
	_number.text = "Chapter %s" % (NUMBERS[chapter] if chapter < NUMBERS.size() else str(chapter))
	_title.text = str(UiData.load_json(UiData.HUD_FILE).get("chapters", {}).get(str(chapter), ""))
	visible = true
	var card := create_tween()
	card.tween_property(self, "modulate:a", 1.0, COMES)
	card.parallel().tween_method(_draw_rule, 0.0, 150.0, COMES * 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	card.tween_interval(STAYS)
	card.tween_property(self, "modulate:a", 0.0, GOES)
	await card.finished
	visible = false
	showing = false


func _draw_rule(half: float) -> void:
	_rule.offset_left = -half
	_rule.offset_right = half
