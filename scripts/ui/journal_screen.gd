extends Control
## The journal: the evidence cards Amelia has collected, from SaveSystem.state.collected_clues, with their titles and words
## from data/clues.json (GameData.clues). The cards are listed on the left; the selected card shows on the right: its title,
## what was found and what it may mean. A clue not yet found has no card. With none collected the screen says so. It opens
## from the Journal button and closes with the cross, Esc, J or the Journal button again. While it is open, gameplay does not
## take movement or E (HudEvents.screen_open), exactly as for the inventory. It refreshes when a clue is added while open.
## Built in the inventory's style with the journal art: the parchment frame (journal_panel.png) behind the reading area, the
## dark bars for the list cards, the crest for the title, and the selected clue's card picture (the "image" in
## data/clues.json, provisional art, any picture works) beside its words. Loaded by path (no class_name).

const SIZE := Vector2(800, 490)
const TITLE_SIZE := Vector2(290, 75)
const CARD_HEIGHT := 60.0
const PANEL_ART := "res://assets/ui/hud/Panels/journal_panel.png"
const BAR_ART := "res://assets/ui/hud/Panels/journal_bar.png"
const BAR_HOVER_ART := "res://assets/ui/hud/Panels/journal_bar_hover.png"
const BAR_SELECTED_ART := "res://assets/ui/hud/Panels/journal_bar_selected.png"
const CREST_ART := "res://assets/ui/hud/Panels/journal_crest.png"
const PICTURE_RECT := Rect2(284, 52, 92, 120)
## Dark ink for the words on the parchment.
const INK := Color("#3b2714")
const INK_HEADING := Color("#7a4a14")
const MUTED := Color(0.86, 0.8, 0.68)
const PANEL_FILL := Color(0.165, 0.114, 0.082, 0.97)
const PANEL_EDGE := Color("#c9a25a")

var _panel: Control
var _list: VBoxContainer
var _cards: Array = []
var _detail: Control
var _detail_nodes: Array = []
var _name: Label
var _picture: TextureRect
var _found_heading: Label
var _found: Label
var _meaning_heading: Label
var _meaning: Label
var _empty_words: Label
var _clue_ids: Array = []
var _selected := ""
var _shown_count := -1


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit_to_viewport()
	get_viewport().size_changed.connect(_fit_to_viewport)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(shade))

	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left = -SIZE.x / 2.0
	_panel.offset_top = -SIZE.y / 2.0
	_panel.offset_right = SIZE.x / 2.0
	_panel.offset_bottom = SIZE.y / 2.0
	add_child(_panel)
	var edge := Panel.new()
	edge.add_theme_stylebox_override("panel", _panel_style())
	_panel.add_child(UiKit.fill(edge))

	_build_title()
	_build_list()
	_build_detail()
	HudEvents.notification_requested.connect(_on_notification)
	refresh()


func _fit_to_viewport() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size


func show_journal() -> void:
	refresh()
	visible = true
	HudEvents.screen_open = true
	if not _cards.is_empty():
		_focus_selected.call_deferred()


func hide_journal() -> void:
	if not visible:
		return
	visible = false
	HudEvents.screen_open = false


## Lists the collected clues that the clue data knows, and fills the card list. The selected card stays selected if it is
## still listed; otherwise the first card is selected.
func refresh() -> void:
	# Rebuilding the cards frees the focused one: remember that a card had focus, and put it back on the selected card.
	var focus_owner := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var had_focus := false
	for card in _cards:
		if focus_owner != null and (focus_owner == card or card.is_ancestor_of(focus_owner)):
			had_focus = true
	_clue_ids = []
	for clue_id in SaveSystem.state.collected_clues:
		if _record(clue_id).size() > 0 and not _clue_ids.has(clue_id):
			_clue_ids.append(clue_id)
	# Discovered photographs follow the clues, under their own heading.
	var photo_ids: Array = []
	for photo_id in SaveSystem.state.evidence:
		if str(GameData.evidence.get(photo_id, {}).get("kind", "")) == "photo":
			photo_ids.append(photo_id)
	_shown_count = _signature()
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_cards = []
	for clue_id in _clue_ids + photo_ids:
		if photo_ids.has(clue_id) and clue_id == photo_ids[0]:
			var heading := UiKit.label(15, UiKit.GOLD)
			heading.name = "photographs_heading"
			heading.text = "Photographs"
			_list.add_child(heading)
		var card := ChoiceButton.new()
		card.setup(str(_record(clue_id).get("title", clue_id)), clue_id, "", 15)
		card.custom_minimum_size = Vector2(0, CARD_HEIGHT)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pressed_choice.connect(_on_card)
		_list.add_child(card)
		_cards.append(card)
		_dress_card(card)
		card.focused_choice.connect(func(_c): _dress_card(card))
	_clue_ids = _clue_ids + photo_ids
	var keep := _clue_ids.find(_selected)
	_select(keep if keep >= 0 else (0 if not _clue_ids.is_empty() else -1))
	if had_focus and visible:
		_focus_selected.call_deferred()


func _select(index: int) -> void:
	_selected = _clue_ids[index] if index >= 0 and index < _clue_ids.size() else ""
	for i in _cards.size():
		_cards[i].is_chosen = i == index
		_dress_card(_cards[i])
	var has_clue := _selected != ""
	for node in _detail_nodes:
		node.visible = has_clue
	_empty_words.visible = not has_clue
	if has_clue:
		var clue: Dictionary = _record(_selected)
		var evidence: Dictionary = GameData.evidence.get(_selected, {})
		_name.text = str(clue.get("title", _selected))
		if evidence.has("facts"):
			# Evidence shows its facts, the observations, and no theory about what they mean.
			_found.text = "\n".join(PackedStringArray((evidence.facts as Array).map(func(fact): return "- " + str(fact))))
			_meaning.text = ""
		else:
			_found.text = str(clue.get("description_found", ""))
			_meaning.text = str(clue.get("description_meaning", ""))
		_found.size.y = 170.0 if _meaning.text == "" else 112.0
		_meaning_heading.visible = _meaning.text != ""
		_meaning.visible = _meaning.text != ""
		var image_path := str(clue.get("image", evidence.get("front", "")))
		var art: Texture2D = UiKit.texture(image_path) if image_path != "" and ResourceLoader.exists(image_path) else null
		_picture.texture = art
		_picture.visible = art != null
		_found.size.x = (PICTURE_RECT.position.x - 12.0 - _found.position.x) if art != null else 338.0
	else:
		_picture.visible = false


## Puts the journal bars on a list card: the plain bar, the hover bar while it has focus, the selected bar when chosen.
func _dress_card(card) -> void:
	# The bars have a glowing line through the middle: the words sit above it.
	card._words.offset_bottom = -CARD_HEIGHT * 0.42
	card._dark.texture = UiKit.texture(BAR_ART)
	card._glow.texture = UiKit.texture(BAR_SELECTED_ART if card.is_chosen else BAR_HOVER_ART)


func _on_card(clue_id: String) -> void:
	_select(_clue_ids.find(clue_id))
	# Selecting a photograph shows its facts here and opens the photo viewer on it.
	if str(GameData.evidence.get(clue_id, {}).get("kind", "")) == "photo":
		HudEvents.photo_view_requested.emit(clue_id)


## The words of a clue or a photograph: the clue record (data/clues.json), or else the evidence record (data/evidence.json).
func _record(clue_id: String) -> Dictionary:
	if GameData.clues.has(clue_id):
		return GameData.clues[clue_id]
	return GameData.evidence.get(clue_id, {})


## Changes when a clue or a piece of evidence is added, so the journal knows to refresh.
func _signature() -> int:
	return SaveSystem.state.collected_clues.size() * 1000 + SaveSystem.state.evidence.size()


## A clue added while the journal is open shows at once. add_clue announces itself with a notice; the signature check in
## _process catches a clue added without one.
func _on_notification(_text: String) -> void:
	if visible and _signature() != _shown_count:
		refresh()


func _process(_delta: float) -> void:
	if visible and _signature() != _shown_count:
		refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# A photo opened from here sits over the journal and owns the keys until it closes.
	var hud := get_node_or_null("/root/Hud")
	if hud != null and hud.get("viewer") != null and hud.viewer.visible:
		return
	var journal_key: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_J
	if event.is_action_pressed("ui_cancel") or journal_key:
		get_viewport().set_input_as_handled()
		hide_journal()


func _build_title() -> void:
	var banner_at := Vector2((SIZE.x - TITLE_SIZE.x) / 2.0, 14.0)
	var banner := UiKit.picture(UiKit.texture(CREST_ART) if ResourceLoader.exists(CREST_ART) else UiKit.texture(UiAssets.BANNER))
	_place(banner, Rect2(banner_at, TITLE_SIZE))
	_panel.add_child(banner)
	var medallion := UiKit.picture(UiKit.texture(UiAssets.ICON_JOURNAL))
	_place(medallion, Rect2(banner_at + Vector2(23, 17), Vector2(40, 40)))
	_panel.add_child(medallion)
	var title := UiKit.label(28, UiKit.GOLD)
	title.text = "Journal"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(title, Rect2(banner_at + Vector2(80, 0), Vector2(TITLE_SIZE.x - 80, TITLE_SIZE.y)))
	_panel.add_child(title)
	var close := CloseCross.new()
	close.pressed.connect(hide_journal)
	_place(close, Rect2(SIZE.x - 64, 20, CloseCross.SIZE.x, CloseCross.SIZE.y))
	_panel.add_child(close)


func _build_list() -> void:
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_list)
	_place(scroll, Rect2(30, 110, 290, 350))
	_panel.add_child(scroll)


func _build_detail() -> void:
	_detail = Control.new()
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_detail, Rect2(340, 110, 430, 350))
	_panel.add_child(_detail)
	var frame := NinePatchRect.new()
	frame.texture = UiKit.texture(PANEL_ART)
	frame.patch_margin_left = 40
	frame.patch_margin_right = 40
	frame.patch_margin_top = 50
	frame.patch_margin_bottom = 40
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(UiKit.fill(frame))
	_name = UiKit.label(20, INK)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_name, Rect2(46, 56, 230, 50))
	_picture = UiKit.picture(null)
	_place(_picture, PICTURE_RECT)
	_detail.add_child(_picture)
	var divider := DecorativeDivider.new()
	_place(divider, Rect2(46, 108, 230, 12))
	_found_heading = UiKit.label(14, INK_HEADING)
	_found_heading.text = "What you found"
	_place(_found_heading, Rect2(46, 122, 338, 20))
	_found = _wrapped(14, Rect2(46, 142, 230, 112))
	_meaning_heading = UiKit.label(14, INK_HEADING)
	_meaning_heading.text = "What it may mean"
	_place(_meaning_heading, Rect2(46, 258, 338, 20))
	_meaning = _wrapped(14, Rect2(46, 276, 338, 40))
	_empty_words = UiKit.label(18, INK)
	_empty_words.text = "Nothing in the journal yet"
	_empty_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_empty_words, Rect2(46, 100, 338, 150))
	_detail_nodes = [_name, divider, _found_heading, _found, _meaning_heading, _meaning]
	for node in _detail_nodes + [_empty_words]:
		_detail.add_child(node)


func _wrapped(font_size: int, rect: Rect2) -> Label:
	var words := UiKit.label(font_size, INK)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(words, rect)
	return words


static func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_FILL
	style.border_color = PANEL_EDGE
	style.set_border_width_all(3)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 14
	return style


func _place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size


## Puts the keyboard focus on the selected card, once the screen is up. The cards may have been rebuilt or the screen
## closed by then, so it checks.
func _focus_selected() -> void:
	var index := _clue_ids.find(_selected)
	if visible and index >= 0 and index < _cards.size() and _cards[index].is_inside_tree():
		_cards[index].focus_button()
