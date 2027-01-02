class_name SceneDialogue
extends Control
## Every line in the game: what people say, Amelia's own remarks, and what things say when used. Lines are strings or
## {"text", "emotion", "voice", "tense", "speaker"}; tense is a sound of the story that comes with the line (Music.tense()); a speaker takes over that line from the one named in say(), and a voice is the name of a recording (see VOICES) that speaks the line. E, Enter, a click or a tap moves on. say() returns once the last line has been dismissed, so a
## scene script can wait.
##
## Two looks. Talking with someone, a pet's moment and the story's own moments play full screen. A remark of Oliver's own, or what
## a thing says when used, is a small caption at the foot of the screen, and the game stays in view (see _is_big).
##
## Full screen (DialogueStage): the room up close behind, the speaker drawn large on their side (Amelia on
## the right, everyone else on the left), the speaker's name in their colour and the words over the room beside them, a
## small arrow at the bottom while a line is up, and Hide and Skip in the bottom corner. The HUD steps aside.
## The speaker's mouth moves for a moment when a line appears.

signal closed
## A line came up (true) or the last one was dismissed (false). The scene passes this on to the HUD.
signal talk_changed(is_open: bool)

## Portrait folders by speaker name. A speaker without one is not drawn.
const PORTRAITS := {
	"Amelia": "res://assets/portraits/amelia/",
	"Evelyn": "res://assets/portraits/evelyn/",
	"Oliver": "res://assets/portraits/oliver/",
	"Henry": "res://assets/portraits/henry/",
	"Elder Ashby": "res://assets/portraits/elder_ashby/",
	"Rose": "res://assets/portraits/rose/",
	"Barnaby": "res://assets/portraits/townsman/",
	"Hattie": "res://assets/portraits/townswoman/",
	"Walter": "res://assets/portraits/walter/",
	"George": "res://assets/portraits/george/",
	"Samuel": "res://assets/portraits/samuel/",
	"Nora": "res://assets/portraits/nora/",
	"Daniel": "res://assets/portraits/daniel/",
	"Eleanor": "res://assets/portraits/eleanor/",
	"Silas": "res://assets/portraits/silas/",
	"The hooded woman": "res://assets/portraits/hooded_woman/",
	"Amelia?": "res://assets/portraits/forest_spirit/", # what calls with her voice in the old garden (finale.gd)
}
## Which side of the screen each speaker stands on. Anyone not listed stands on the left.
const STAGE_SIDES := {"Amelia": "right"}
## The colour of each speaker's name. Anyone not listed gets the default.
const NAME_COLOURS := {
	"Amelia": Color("#ff7ac8"),
	"Oliver": Color("#7cc4ff"),
	"Evelyn": Color("#9be08f"),
	"Henry": Color("#ffb46b"),
	"Rose": Color("#ff8f8f"),
	"Radio": Color("#d9c7a6"),
	"Walter": Color("#8fd0c8"),
	"George": Color("#8fb4ea"),
	"Samuel": Color("#e8c26a"),
	"Nora": Color("#f2b84b"),
	"Daniel": Color("#6fc7bd"),
	"Eleanor": Color("#c9a6e8"),
	"Silas": Color("#d98f7a"),
	"The hooded woman": Color("#b9cf8a"),
	"Amelia?": Color("#a79bc4"),
}
const NAME_COLOUR := Color("#ffd27a")
const FONTS := ["Trebuchet MS", "Segoe UI", "Helvetica Neue", "Arial"]
## The words' width, as a share of the screen's width. Every line is laid out at this width, whichever side it is on.
const TEXT_WIDTH := 0.58
## Where the words start, as a share of the screen's width: beside a speaker on the left, beside one on the right, or
## with nobody drawn.
const TEXT_X := {"left": 0.31, "right": 0.11, "none": 0.21}
const NAME_Y := 0.69
const TEXT_Y := 0.755
## On Skip, each line shows for this long before the next.
const SKIP_SECONDS := 0.08
## After the last line, the stage waits this long for the scene's next line before it goes down, so a conversation of
## many speakers stays on one stage.
const STAGE_GRACE := 0.2
## When a line appears, the talking expression shows for this long, then the line's own expression.
const TALK_SECONDS := 1.2
const TALK_FRAME := "talk_02"
## Recorded lines, <voice>.mp3, and how the mouth goes with each, <voice>.json (made by tools/make_lip_track.mjs).
const VOICES := "res://assets/audio/voices/"
const LIPS := "res://data/voices/"
## The talking faces, from closed lips to wide open, each with how open (0 to 1) the recording has to be for it.
const MOUTHS := [["talk_04", 0.72], ["talk_03", 0.42], ["talk_02", 0.14], ["talk_01", 0.0]]
## A mouth stays at least this long, so it does not flicker.
const MOUTH_SECONDS := 0.07
## Whose words are a remark when nobody else is in the talk: Oliver's own (the player), and what things say.
const REMARKS := ["", "Oliver", "Guest", "Browser", "Customer", "Reader"]
const CAPTION_WIDTH := 640.0
const CAPTION_PAD := Vector2(20, 9)
const CAPTION_FOOT := 16.0
## Lines of text a page holds. A longer line is shown on more than one page.
const MAX_LINES := 2

var is_open := false
var _queue: Array = []
var _speaker_label: Label
var _text_label: Label
var _portrait_folder := ""
var _emotion := "neutral"
var _talk_left := 0.0
var _speaker := ""
var _voice: AudioStreamPlayer
var _lips: Dictionary = {}
var _mouth_left := 0.0
var _textures := {}
## The full-screen stage behind the words, first in this box's UI layer.
var stage: DialogueStage
## Whether the line that is up is a small caption, and the caption's box.
var small := false
var _caption: Panel
## The noticeboard, while it is being read (read_board).
var board: NoticeboardView
## The talk that begins next is a conversation or a story moment, so its first remark is full screen as well.
var _big_next := false
var _hide_button: Button
var _skip_button: Button
var _more: MoreArrow
var _ui_hidden := false
var _skipping := false
var _skip_left := 0.0
var _grace_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_caption = Panel.new()
	_caption.name = "Caption"
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.06, 0.04, 0.86)
	box.border_color = Color("#c9a25a")
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	_caption.add_theme_stylebox_override("panel", box)
	_caption.visible = false
	add_child(_caption)
	_speaker_label = _label(26, 700)
	_speaker_label.add_theme_constant_override("outline_size", 6)
	_text_label = _label(23, 500)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text_label.add_theme_color_override("font_color", Color("#fbf6ef"))
	_more = MoreArrow.new()
	_more.size = Vector2(22, 16)
	add_child(_more)
	_hide_button = _pill("Hide", Color("#c0272f"), MoreArrow.Glyph.DOWN, _hide_words)
	_skip_button = _pill("Skip", Color("#1b8ad1"), MoreArrow.Glyph.SKIP, _skip_talk)
	_layout()
	visible = false
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = &"Sound"
	_voice.finished.connect(_refresh_portrait)
	add_child(_voice)
	stage = DialogueStage.new()
	stage.name = "DialogueStage"
	_attach_stage.call_deferred()


func _label(font_size: int, weight: int) -> Label:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(FONTS)
	font.font_weight = weight
	var label := Label.new()
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## A rounded Hide or Skip button for the bottom corner: white-edged, coloured, with its word and a small glyph.
func _pill(word: String, colour: Color, glyph: MoreArrow.Glyph, action: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size = Vector2(92, 32)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = word
	var font := SystemFont.new()
	font.font_names = PackedStringArray(FONTS)
	font.font_weight = 700
	button.add_theme_font_override("font", font)
	button.add_theme_font_size_override("font_size", 17)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color.WHITE)
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = colour.lightened(0.12) if state == "hover" else colour.darkened(0.15) if state == "pressed" else colour
		box.border_color = Color.WHITE
		box.set_border_width_all(2)
		box.set_corner_radius_all(16)
		box.content_margin_left = 14
		button.add_theme_stylebox_override(state, box)
	var icon := MoreArrow.new(glyph)
	icon.bob = false
	icon.size = Vector2(18, 12)
	icon.position = Vector2(button.size.x - 30, (button.size.y - icon.size.y) / 2.0)
	button.add_child(icon)
	button.pressed.connect(action)
	add_child(button)
	return button


## The stage goes first in this box's layer, under the scene's fade, so a fade to black covers it too.
func _attach_stage() -> void:
	var layer := get_parent()
	if layer == null or stage.get_parent() != null:
		return
	layer.add_child(stage)
	layer.move_child(stage, 0)


## The words and the buttons over the whole screen. The words start beside the speaker's side.
func _layout(on_side: String = "none") -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view
	_speaker_label.add_theme_font_size_override("font_size", 17 if small else 26)
	_text_label.add_theme_font_size_override("font_size", 19 if small else 23)
	if small:
		_text_label.size = Vector2(minf(CAPTION_WIDTH, view.x - 40.0) - CAPTION_PAD.x * 2.0 - 24.0, 0)
		return
	var x: float = view.x * TEXT_X.get(on_side, TEXT_X.none)
	_speaker_label.position = Vector2(x, view.y * NAME_Y)
	_speaker_label.size = Vector2(view.x * TEXT_WIDTH, 36)
	_text_label.position = Vector2(x, view.y * TEXT_Y)
	_text_label.size = Vector2(view.x * TEXT_WIDTH, view.y * 0.16)
	_more.base_position = Vector2((view.x - _more.size.x) / 2.0, view.y - 30)
	_more.position = _more.base_position
	_skip_button.position = Vector2(view.x - _skip_button.size.x - 12, view.y - _skip_button.size.y - 10)
	_hide_button.position = _skip_button.position - Vector2(_hide_button.size.x + 10, 0)


## Puts the caption's box round the words of the page that is up.
func _place_caption() -> void:
	var view := get_viewport().get_visible_rect().size
	var line := _text_label.get_line_height() + _text_label.get_theme_constant("line_spacing")
	var words := Vector2(_text_label.size.x, line * clampi(_text_label.get_line_count(), 1, MAX_LINES))
	var name_high := 23.0 if _speaker_label.text != "" else 0.0
	_caption.size = Vector2(words.x + CAPTION_PAD.x * 2.0 + 24.0, words.y + name_high + CAPTION_PAD.y * 2.0)
	_caption.position = Vector2((view.x - _caption.size.x) / 2.0, view.y - _caption.size.y - CAPTION_FOOT)
	_speaker_label.position = _caption.position + CAPTION_PAD
	_speaker_label.size = Vector2(words.x, name_high)
	_text_label.position = _caption.position + CAPTION_PAD + Vector2(0, name_high)
	_text_label.size = words
	_more.base_position = _caption.position + _caption.size - _more.size - Vector2(12, 12)
	_more.position = _more.base_position


## Shows the noticeboard up close with its notices (see NoticeboardView), until the next press.
func read_board(picture: String, notices: Array) -> void:
	_queue.clear()
	_layout()
	small = false
	_ui_hidden = false
	is_open = true
	visible = true
	board = NoticeboardView.new(picture, notices)
	add_child(board)
	board.lay_out(size)
	for part in [_speaker_label, _text_label, _hide_button, _skip_button, _caption]:
		part.visible = false
	_more.base_position = Vector2((size.x - _more.size.x) / 2.0, size.y - 26.0)
	_more.visible = true
	_more.move_to_front()
	_menu_sound("open")
	talk_changed.emit(true)
	await closed


func _menu_sound(id: String) -> void:
	var events := get_node_or_null("/root/HudEvents")
	if events != null:
		events.menu_sound.emit(id)


## Says what is coming, before the first line of a talk of several parts ([[speaker, line, ...], ...]): with anyone but Oliver in it, it
## is a conversation from its first line on.
func conversation(parts: Array) -> void:
	if parts.any(func(part): return not REMARKS.has(part[0])):
		_big_next = true


## The next line is a moment of the story (something found out, a letter), full screen even when Oliver is alone.
func story_moment() -> void:
	_big_next = true


## Whether a line is full screen: someone else speaks, the talk is already full screen, a pet is being talked to, or it was announced.
func _is_big(speaker: String) -> bool:
	return _big_next or not REMARKS.has(speaker) or stage.visible and not stage.closing or stage.is_about_pet(_host())


## Shows the lines one at a time, with the speaker's name (or no name if speaker is empty).
func say(speaker: String, lines: Array) -> void:
	if lines.is_empty():
		return
	_queue.clear()
	if stage.get_parent() == null:
		_attach_stage()
	small = not _is_big(speaker)
	_big_next = false
	for line in lines:
		var entry := _as_entry(line)
		if not line is Dictionary or not line.has("speaker"):
			entry["speaker"] = speaker
		_turn_to(entry.speaker) # the pages are measured for the side the words stand on
		_queue_pages(entry)
	is_open = true
	visible = true
	_ui_hidden = false
	_grace_left = 0.0
	if not small:
		stage.open(_host())
		_set_stage_flag(true)
	talk_changed.emit(true)
	_show(_queue.pop_front())
	_set_words_visible(true)
	await closed


## Gives the word to a speaker: their name, face and side of the screen.
func _turn_to(speaker: String) -> void:
	_speaker = speaker
	_portrait_folder = PORTRAITS.get(speaker, "") if not small else ""
	_layout(STAGE_SIDES.get(speaker, "left") if _portrait_folder != "" else "none")
	_speaker_label.text = speaker
	_speaker_label.add_theme_color_override("font_color", NAME_COLOURS.get(speaker, NAME_COLOUR))


## The scene this box belongs to (the one with the player in it), or null.
func _host() -> Node:
	var node := get_parent()
	while node != null and node.get("scripted") == null:
		node = node.get_parent()
	return node


## Tells the HUD whether the stage is up (HudEvents.dialogue_stage). Looked up at run time: this script is also built by
## tests before the autoloads exist.
func _set_stage_flag(on: bool) -> void:
	var events := get_node_or_null("/root/HudEvents")
	if events != null:
		events.dialogue_stage = on


func _close_stage() -> void:
	stage.close()
	_skipping = false
	_set_stage_flag(false)


## Hide: the words and the speaker step aside to show the room; the next click or E brings them back.
func _hide_words() -> void:
	_ui_hidden = true
	_set_words_visible(false)


func _set_words_visible(on: bool) -> void:
	_speaker_label.visible = on and _speaker_label.text != ""
	_text_label.visible = on
	_hide_button.visible = on and not small
	_skip_button.visible = on and not small
	_caption.visible = on and small
	_more.visible = on
	stage.figure.visible = on and stage.figure.texture != null and _portrait_folder != ""


## Skip: the rest of the conversation goes by quickly, line after line, until it ends.
func _skip_talk() -> void:
	_skipping = true
	_skip_left = 0.0


## Moves on to the next line, or closes after the last one.
func advance() -> void:
	if not is_open:
		return
	if _ui_hidden:
		_ui_hidden = false
		_set_words_visible(true)
		return
	if board != null:
		board.queue_free()
		board = null
		_menu_sound("close")
	if _queue.is_empty():
		_voice.stop()
		is_open = false
		visible = false
		_talk_left = 0.0
		# The room stays up for a moment in case the scene's next line follows (see _follow_stage).
		_grace_left = STAGE_GRACE
		talk_changed.emit(false)
		closed.emit()
		return
	_show(_queue.pop_front())


func _process(delta: float) -> void:
	if _skipping and is_open:
		_skip_left -= delta
		if _skip_left <= 0.0:
			_skip_left = SKIP_SECONDS
			advance()
	_follow_stage(delta)
	if _voice.playing:
		_move_mouth(delta)
		return
	if _talk_left <= 0.0 or not stage.figure.visible:
		return
	_talk_left -= delta
	if _talk_left <= 0.0:
		_refresh_portrait()


## Takes the stage down now, for a scripted scene that goes on without words (supper).
func end_conversation() -> void:
	if not is_open and stage != null and stage.visible and not stage.closing:
		_close_stage()


## Takes the stage down once a conversation is over: no line open, and the scene no longer scripted, for a moment.
func _follow_stage(delta: float) -> void:
	if is_open or stage == null or not stage.visible or stage.closing:
		return
	var host := _host()
	if host != null and is_instance_valid(host) and host.get("scripted") == true and not host.get("transitioning"):
		_grace_left = STAGE_GRACE
		return
	_grace_left -= delta
	if _grace_left <= 0.0:
		_close_stage()


func _gui_input(event: InputEvent) -> void:
	# A touch also arrives as an emulated mouse click. Only the real click or the touch counts, so one tap moves on once.
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
	elif event is InputEventScreenTouch and event.pressed:
		advance()


func _exit_tree() -> void:
	# A scene left mid-line takes its box with it, so the HUD must not stay hidden.
	if is_open:
		talk_changed.emit(false)
	_set_stage_flag(false)


func _as_entry(line) -> Dictionary:
	if line is Dictionary:
		return {"text": str(line.get("text", "")), "emotion": str(line.get("emotion", "neutral")), "voice": str(line.get("voice", "")), "tense": str(line.get("tense", "")), "speaker": str(line.get("speaker", ""))}
	return {"text": str(line), "emotion": "neutral", "voice": "", "tense": "", "speaker": ""}


## Queues a line as one or more pages, so a long line is read over several taps. Its voice begins with the first page.
func _queue_pages(entry: Dictionary) -> void:
	var pages := pages_for(entry.text)
	if pages.is_empty():
		_queue.append(entry)
		return
	for i in pages.size():
		_queue.append({"text": pages[i], "emotion": entry.emotion, "voice": entry.voice if i == 0 else "", "tense": entry.get("tense", "") if i == 0 else "", "goes_on": i > 0, "speaker": entry.speaker})


## The pages a line is shown on. Whole sentences are packed into each page while they fit in MAX_LINES lines.
## A sentence too long for one page is cut at its words. Joined with spaces, the pages give back the line.
func pages_for(text: String) -> Array:
	var pages: Array = []
	var current := ""
	for sentence in _sentences(text):
		var joined: String = sentence if current.is_empty() else current + " " + sentence
		if _fits(joined):
			current = joined
		else:
			if not current.is_empty():
				pages.append(current)
			current = sentence
		while not current.is_empty() and not _fits(current):
			var cut := _longest_fit(current)
			pages.append(cut)
			current = current.substr(cut.length()).strip_edges()
	if not current.is_empty():
		pages.append(current)
	return pages


## Whether the text fits in MAX_LINES lines.
func _fits(text: String) -> bool:
	_text_label.text = text
	return _text_label.get_line_count() <= MAX_LINES


## The longest run of whole words from the start of the text that fits one page. Always at least one word.
func _longest_fit(text: String) -> String:
	var words := text.split(" ", false)
	var best: String = words[0]
	var prefix := ""
	for word in words:
		var candidate: String = word if prefix.is_empty() else prefix + " " + word
		if not _fits(candidate):
			break
		prefix = candidate
	return prefix if not prefix.is_empty() else best


## The sentences of a text. Each ends after its full stop, question or exclamation mark, and any closing quote after it.
func _sentences(text: String) -> Array:
	var normal := " ".join(text.split(" ", false))
	var sentences: Array = []
	var start := 0
	var i := 0
	while i < normal.length():
		if normal[i] in [".", "!", "?"]:
			var end := i
			if end + 1 < normal.length() and normal[end + 1] in ["'", "\""]:
				end += 1
			if end + 1 >= normal.length() or normal[end + 1] == " ":
				sentences.append(normal.substr(start, end + 1 - start).strip_edges())
				start = end + 1
				i = end
		i += 1
	var rest := normal.substr(start).strip_edges()
	if not rest.is_empty():
		sentences.append(rest)
	return sentences


func _show(entry: Dictionary) -> void:
	if entry.speaker != _speaker:
		_turn_to(entry.speaker)
	_text_label.text = entry.text
	_emotion = entry.emotion
	if not entry.get("goes_on", false):
		_speak(entry.voice)
	if entry.get("tense", "") != "" and not _skipping:
		var music := get_node_or_null("/root/Music")  # Looked up at run time, as HudEvents is.
		if music:
			music.tense(entry.tense)
	if small:
		_talk_left = 0.0
		_place_caption()
		return
	var has_art := _portrait_folder != ""
	_talk_left = TALK_SECONDS if has_art else 0.0
	stage.show_speaker(_texture(TALK_FRAME) if has_art else null, STAGE_SIDES.get(_speaker, "left"))


## Plays the recording of a line. Nothing is heard for a line without one, or while Skip runs through the talk.
func _speak(voice: String) -> void:
	_voice.stop()
	_lips = {}
	if voice == "" or _skipping:
		return
	var path := VOICES + voice + ".mp3"
	if not ResourceLoader.exists(path):
		push_error("[SceneDialogue] There is no recording '%s'." % path)
		return
	if FileAccess.file_exists(LIPS + voice + ".json"):
		_lips = JSON.parse_string(FileAccess.get_file_as_string(LIPS + voice + ".json"))
	_mouth_left = 0.0
	_voice.stream = load(path)
	_voice.play()


## The speaker's mouth follows the recording that is playing.
func _move_mouth(delta: float) -> void:
	_talk_left = 0.0
	_mouth_left -= delta
	if _mouth_left > 0.0 or _lips.is_empty() or not stage.figure.visible:
		return
	_mouth_left = MOUTH_SECONDS
	var at := clampi(roundi(_voice.get_playback_position() * float(_lips.rate)), 0, _lips.open.size() - 1)
	for mouth in MOUTHS:
		if float(_lips.open[at]) >= mouth[1]:
			stage.set_speaker_texture(_texture(mouth[0]))
			return


func _refresh_portrait() -> void:
	stage.set_speaker_texture(_texture(TALK_FRAME if _talk_left > 0.0 else _emotion))


## The portrait image for a frame name, falling back to neutral if that expression has no image.
func _texture(frame: String) -> Texture2D:
	var path: String = _portrait_folder + frame + ".png"
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	if _textures[path] == null:
		return null if frame == "neutral" else _texture("neutral")
	return _textures[path]


## The small arrow at the bottom while a line is up (it bobs gently), and the glyphs on the Hide and Skip buttons.
class MoreArrow:
	extends Control

	enum Glyph { DOWN, SKIP }

	var glyph: Glyph = Glyph.DOWN
	var bob := true
	var base_position := Vector2.ZERO
	var _time := 0.0

	func _init(kind: Glyph = Glyph.DOWN) -> void:
		glyph = kind
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not bob or not visible:
			return
		_time += delta
		position = base_position + Vector2(0, 3.0 * sin(_time * 4.0))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		match glyph:
			Glyph.DOWN:
				if bob:
					draw_colored_polygon(PackedVector2Array([Vector2(-2, -2), Vector2(w + 2, -2), Vector2(w / 2.0, h + 3)]), Color.WHITE)
				var colour := Color("#e8423f") if bob else Color.WHITE
				draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w / 2.0, h)]), colour)
			Glyph.SKIP:
				draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w / 2.0, h / 2.0), Vector2(0, h)]), Color.WHITE)
				draw_colored_polygon(PackedVector2Array([Vector2(w / 2.0, 0), Vector2(w, h / 2.0), Vector2(w / 2.0, h)]), Color.WHITE)
