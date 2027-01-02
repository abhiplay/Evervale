class_name NotificationSystem
extends Control
## A short notice above the prompt, such as "Nothing to use here yet.". It fades in, holds for a moment, and fades out. A new
## notice replaces the one showing.

const SIZE := Vector2(300, 46)
const HOLD_SECONDS := 2.4
## The frame grows with the words: room for its ends, and the longest line before they go on a second one.
const ENDS := 84.0
const LONGEST := 520.0
const TWO_LINES := 68.0
## A long notice stays long enough to read.
const LETTERS_A_SECOND := 18.0

## A talk must have been over for this long before the notices that waited for it come.
const AFTER_TALK := 0.5

var _label: Label
var _talking := false
var _quiet := 0.0
var _waiting: Array[String] = []
var _tween: Tween


func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := BasePanel.new()
	frame.setup(UiAssets.PANEL_SMALL, 28, 26)
	add_child(UiKit.fill(frame))
	_label = UiKit.label(16, UiKit.GOLD_LIT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var inside := UiKit.fill(_label)
	inside.offset_left = ENDS / 2.0
	inside.offset_right = -ENDS / 2.0
	add_child(inside)
	visible = false
	HudEvents.dialogue_changed.connect(_on_talk)


## Nothing shows over a talk: what is said then waits until it is over, and then comes one after the other.
func show_text(text: String) -> void:
	if _talking or not _waiting.is_empty():
		if not _waiting.has(text):
			_waiting.append(text)
		return
	_show(text)


func _on_talk(is_open: bool) -> void:
	_talking = is_open
	_quiet = 0.0
	if is_open and visible:
		# The one that is up makes room, and comes back after the talk.
		_tween.kill()
		visible = false
		if not _waiting.has(_label.text):
			_waiting.push_front(_label.text)


func _process(delta: float) -> void:
	if _waiting.is_empty() or _talking or visible:
		return
	_quiet += delta
	if _quiet >= AFTER_TALK:
		_show(_waiting.pop_front())


func _show(text: String) -> void:
	_label.text = text
	var font := _label.get_theme_font("font")
	var words := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")).x
	var wraps := words > LONGEST
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	custom_minimum_size = Vector2(maxf(SIZE.x, minf(words, LONGEST) + ENDS), TWO_LINES if wraps else SIZE.y)
	if _tween:
		_tween.kill()
	visible = true
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.25)
	_tween.tween_interval(maxf(HOLD_SECONDS, text.length() / LETTERS_A_SECOND))
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(func(): visible = false)
