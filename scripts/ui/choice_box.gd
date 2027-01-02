extends Control
## A question with a few answers, at the foot of the screen: the player has to choose one (no class_name; load it by path).
## Add it to the layer of the dialogue box, and wait for `chosen`, which gives the id of the answer. It takes itself away.
## The mouse, the arrow keys with Enter, or E choose. Nothing else can be used meanwhile (HudEvents.screen_open).

signal chosen(id: String)

const BUTTON := Vector2(320, 50)
const GAP := 18.0
const PAD := 18.0

var _question: String
var _answers: Array
var _focused := ""
var _done := false


## answers: [[id, words], ...]
func _init(question: String = "", answers: Array = []) -> void:
	_question = question
	_answers = answers
	name = "ChoiceBox"


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudEvents.screen_open = true
	var wide := BUTTON.x * _answers.size() + GAP * (_answers.size() - 1)
	var panel := Panel.new()
	var look := StyleBoxFlat.new()
	look.bg_color = Color(0.09, 0.06, 0.04, 0.92)
	look.border_color = Color("#c9a25a")
	look.set_border_width_all(1)
	look.set_corner_radius_all(12)
	panel.add_theme_stylebox_override("panel", look)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = Vector2(wide + PAD * 2.0, BUTTON.y + 58.0 + PAD)
	panel.position = Vector2((get_viewport_rect().size.x - panel.size.x) / 2.0, get_viewport_rect().size.y - panel.size.y - 28.0)
	add_child(panel)
	var words := UiKit.label(20, UiKit.CREAM)
	words.text = _question
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.position = Vector2(PAD, 14)
	words.size = Vector2(wide, 30)
	panel.add_child(words)
	var first: ChoiceButton = null
	for i in _answers.size():
		var button := ChoiceButton.new()
		button.setup(_answers[i][1], _answers[i][0], "", 17)
		button.custom_minimum_size = BUTTON
		button.size = BUTTON
		button.position = Vector2(PAD + i * (BUTTON.x + GAP), 56)
		button.pressed_choice.connect(choose)
		button.focused_choice.connect(func(id: String): _focused = id)
		panel.add_child(button)
		if first == null:
			first = button
	first.focus_button.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _focused != "":
		get_viewport().set_input_as_handled()
		choose(_focused)


func choose(id: String) -> void:
	if _done:
		return
	_done = true
	HudEvents.screen_open = false
	chosen.emit(id)
	queue_free()


## The scene was left while the question stood open.
func _exit_tree() -> void:
	if not _done:
		HudEvents.screen_open = false
