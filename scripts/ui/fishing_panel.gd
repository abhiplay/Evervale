extends Control
## What is on the screen while Oliver fishes (scripts/fishing.gd): the bar at the foot of it for the cast, the bite and the line, the card with
## the fish he has caught, and the fish book with every kind, those not caught yet as dark shapes. No class_name; load it by path.

const Log := preload("res://scripts/fishing_log.gd")
const FILL := Color(0.165, 0.114, 0.082, 0.95)
const EDGE := Color("#c9a25a")
const DARK := Color(0.07, 0.045, 0.035, 0.95)
const GOOD := Color("#d9a83f")
const TIGHT := Color("#c0402b")
const LOOSE := Color("#4f7f95")
const BAR := Vector2(460, 96)
const CARD := Vector2(440, 372)
const BOOK := Vector2(880, 500)
## The part of the line's bar that is neither slack nor about to break.
const EASY := [0.14, 0.78]

var fishing: Node
var book_open := false
var _bar: Control
var _words: Label
var _keys: HBoxContainer
var _card: Control
var _book: Control
var _said := 0.0
var _shapes := {}


func _ready() -> void:
	name = "FishingPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar = _box(BAR, Vector2(0.5, 1.0), Vector2(0, -BAR.y / 2.0 - 14.0))
	_bar.draw.connect(_draw_bar)
	_words = UiKit.label(17, UiKit.CREAM)
	_words.name = "Words"
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.position = Vector2(8, 8)
	_words.size = Vector2(BAR.x - 16, 24)
	_bar.add_child(_words)
	_keys = HBoxContainer.new()
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.add_theme_constant_override("separation", 12)
	_keys.position = Vector2(8, BAR.y - 32)
	_keys.size = Vector2(BAR.x - 16, 26)
	_bar.add_child(_keys)
	_button(_keys, "Fish book  (B)", func(): show_book(true)).name = "Book"
	_button(_keys, "Stop  (Esc)", func(): fishing.leave()).name = "Stop"


## A framed box, held at a place of the screen (0 to 1 each way), its middle moved by `by`.
func _box(size_: Vector2, at: Vector2, by := Vector2.ZERO) -> Panel:
	var box := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = FILL
	style.border_color = EDGE
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 8
	box.add_theme_stylebox_override("panel", style)
	box.anchor_left = at.x
	box.anchor_right = at.x
	box.anchor_top = at.y
	box.anchor_bottom = at.y
	box.offset_left = by.x - size_.x / 2.0
	box.offset_right = by.x + size_.x / 2.0
	box.offset_top = by.y - size_.y / 2.0
	box.offset_bottom = by.y + size_.y / 2.0
	add_child(box)
	return box


func _button(parent: Node, text: String, does: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", UiKit.font())
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(does)
	parent.add_child(button)
	return button


func _text(parent: Control, words: String, font_size: int, colour: Color, wide := 0.0) -> Label:
	var label := UiKit.label(font_size, colour)
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wide > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wide
	parent.add_child(label)
	return label


## True where the mouse is on a button of this panel: the click is the button's, not a pull on the rod.
func over_button(at: Vector2) -> bool:
	for button in find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.get_global_rect().has_point(at):
			return true
	return false


# ---------------------------------------------------------------- the bar

## The stage has changed.
func refresh() -> void:
	var stages = fishing.Stage
	visible = fishing.stage != stages.OFF
	_said = 0.0
	if book_open:
		show_book(false)
	if _card != null:
		_card.queue_free()
		_card = null
	_bar.visible = fishing.stage != stages.SHOW and fishing.stage != stages.LAND
	_keys.visible = fishing.stage == stages.AIM
	if fishing.stage == stages.SHOW:
		_make_card()
	step(0.0)


## Something to tell for a moment: why the hook is empty.
func say(words: String) -> void:
	_words.text = words
	_said = 2.4


func step(delta: float) -> void:
	_said = maxf(0.0, _said - delta)
	var stages = fishing.Stage
	if _said == 0.0:
		match fishing.stage:
			stages.AIM:
				_words.text = "Press E to cast. Further out, rarer fish."
			stages.FLY, stages.WAIT:
				_words.text = "Wait until the float goes under…"
			stages.BITE:
				_words.text = "Now! Press E!"
			stages.REEL:
				_words.text = "It pulls! Let go!" if fishing.running else "Hold E to wind in. Let go when the line is tight."
	_words.add_theme_color_override("font_color", UiKit.GOLD_LIT if fishing.stage == stages.BITE or (fishing.stage == stages.REEL and fishing.running) or _said > 0.0 else UiKit.CREAM)
	_bar.queue_redraw()


func _draw_bar() -> void:
	var stages = fishing.Stage
	var bar := Rect2(24, 38, BAR.x - 48, 14)
	match fishing.stage:
		stages.AIM:
			_bar.draw_rect(bar, DARK)
			for i in 40:
				var t := i / 40.0
				_bar.draw_rect(Rect2(bar.position + Vector2(t * bar.size.x, 0), Vector2(bar.size.x / 40.0 + 0.5, bar.size.y)), DARK.lerp(LOOSE.lerp(GOOD, t), 0.35 + 0.5 * t))
			_marker(bar, fishing.reach)
		stages.BITE:
			var left: float = 1.0 - fishing._time / fishing._for
			_bar.draw_rect(bar, DARK)
			_bar.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(left, 0.0, 1.0), bar.size.y)), GOOD)
			_bar.draw_rect(bar, EDGE, false, 1.0)
		stages.REEL:
			# The line: slack at the left, about to break at the right.
			_bar.draw_rect(bar, DARK)
			_part(bar, 0.0, EASY[0], LOOSE)
			_part(bar, EASY[0], EASY[1], GOOD)
			_part(bar, EASY[1], 1.0, TIGHT)
			_marker(bar, fishing.tension)
			# The way in: the fish on the right comes to him on the left.
			var way := Rect2(24, 72, BAR.x - 48, 4)
			_bar.draw_rect(way, DARK)
			_bar.draw_rect(Rect2(way.position, Vector2(way.size.x, way.size.y)), Color(EDGE, 0.5))
			var x: float = lerpf(way.end.x - 14.0, way.position.x + 14.0, fishing.way)
			_bar.draw_texture_rect(_shape(fishing.hooked.id), Rect2(x - 24, way.position.y - 13, 48, 30), false, Color(0.96, 0.88, 0.68))


func _part(bar: Rect2, from: float, to: float, colour: Color) -> void:
	_bar.draw_rect(Rect2(bar.position + Vector2(bar.size.x * from, 0), Vector2(bar.size.x * (to - from), bar.size.y)), Color(colour, 0.85))


func _marker(bar: Rect2, at: float) -> void:
	_bar.draw_rect(bar, EDGE, false, 1.0)
	var x := bar.position.x + bar.size.x * at
	_bar.draw_rect(Rect2(x - 2.5, bar.position.y - 5, 5, bar.size.y + 10), DARK)
	_bar.draw_rect(Rect2(x - 1.5, bar.position.y - 4, 3, bar.size.y + 8), UiKit.GOLD_LIT)


## A fish as a plain white shape, to be coloured: what is on the hook is not known until it is out of the water.
func _shape(id: String) -> Texture2D:
	if not _shapes.has(id):
		var image: Image = (load(Log.icon(id)) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		image = image.get_region(Rect2i(0, 72, 384, 240))
		image.resize(192, 120, Image.INTERPOLATE_LANCZOS)
		var bytes := image.get_data()
		for i in range(0, bytes.size(), 4):
			bytes[i] = 255
			bytes[i + 1] = 255
			bytes[i + 2] = 255
		_shapes[id] = ImageTexture.create_from_image(Image.create_from_data(192, 120, false, Image.FORMAT_RGBA8, bytes))
	return _shapes[id]


func _picture(parent: Control, id: String, known: bool, size_: Vector2) -> TextureRect:
	var texture: Texture2D
	if known:
		var atlas := AtlasTexture.new()
		atlas.atlas = load(Log.icon(id))
		atlas.region = Rect2(0, 72, 384, 240)
		texture = atlas
	else:
		texture = _shape(id)
	var picture := UiKit.picture(texture)
	picture.custom_minimum_size = size_
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if not known:
		picture.modulate = Color(0.05, 0.03, 0.02, 0.85)
	parent.add_child(picture)
	return picture


# ---------------------------------------------------------------- the catch

func _make_card() -> void:
	var one: Dictionary = fishing.hooked
	var result: Dictionary = fishing.result
	_card = _box(CARD, Vector2(0.5, 0.5), Vector2(0, -20))
	_card.name = "Catch"
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 20
	column.offset_right = -20
	column.offset_top = 12
	column.offset_bottom = -14
	_card.add_child(column)
	var tag := "You caught one!"
	if result.first:
		tag = "A new fish!"
	elif result.record:
		tag = "Your heaviest yet!"
	_text(column, tag, 16, UiKit.GOLD_LIT).name = "Tag"
	_picture(column, one.id, true, Vector2(256, 150))
	_text(column, one.name, 27, UiKit.GOLD).name = "FishName"
	_text(column, Log.kilos(fishing.weight), 23, UiKit.CREAM).name = "Weight"
	_text(column, one.line, 15, UiKit.CREAM, CARD.x - 40).name = "Line"
	_text(column, "+%d fame   ·   %s, %d in all" % [int(result.fame), Log.rank(), Log.fame()], 15, UiKit.GOLD).name = "Fame"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	_button(row, "Go on  (E)" if not result.wanted.is_empty() else "Cast again  (E)", func(): fishing.go_on())
	_button(row, "Fish book  (B)", func(): show_book(true))
	if result.wanted.is_empty():
		_button(row, "Stop  (Esc)", func(): fishing.leave())
	_card.pivot_offset = CARD / 2.0
	_card.scale = Vector2.ONE * 0.85
	_card.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_card, "modulate:a", 1.0, 0.15)


# ---------------------------------------------------------------- the fish book

func show_book(on: bool) -> void:
	book_open = on
	if _book != null:
		_book.queue_free()
		_book = null
	if _card != null:
		_card.visible = not on
	if not on:
		return
	_book = _box(BOOK, Vector2(0.5, 0.5))
	_book.name = "FishBook"
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 18
	column.offset_right = -18
	column.offset_top = 8
	column.offset_bottom = -10
	_book.add_child(column)
	var caught: Dictionary = Log.book().caught
	_text(column, "Fish Book", 25, UiKit.GOLD)
	_text(column, "%s   ·   %d fame   ·   %d of %d kinds" % [Log.rank(), Log.fame(), caught.size(), Log.data().fish.size()], 15, UiKit.CREAM).name = "Standing"
	for water in [["lake", "The lake"], ["beach", "The beach"]]:
		_text(column, water[1], 16, UiKit.GOLD_LIT)
		var kinds: Array = Log.data().fish.filter(func(one): return one.water == water[0])
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		column.add_child(row)
		for one in kinds:
			_entry(row, one, caught.get(one.id, {}))
	var asked := Log.wanted()
	if not asked.is_empty():
		var kind := Log.fish(asked[0].fish)
		var least := float(asked[0].min)
		_text(column, "Walter is waiting for: %s%s" % [kind.name, ", %s or more" % Log.kilos(least) if least > 0.0 else ""], 15, UiKit.CREAM).name = "Wanted"
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	column.add_child(foot)
	_button(foot, "Close  (Esc)", func(): show_book(false))


func _entry(row: Control, one: Dictionary, had: Dictionary) -> void:
	var cell := VBoxContainer.new()
	cell.name = "Fish_" + one.id
	cell.custom_minimum_size = Vector2(116, 0)
	cell.add_theme_constant_override("separation", 0)
	row.add_child(cell)
	_picture(cell, one.id, not had.is_empty(), Vector2(112, 72))
	var named := _text(cell, one.name if not had.is_empty() else "?", 14, UiKit.GOLD if not had.is_empty() else UiKit.CREAM, 116)
	named.custom_minimum_size.y = 36
	named.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text(cell, "Best %s\n%d caught" % [Log.kilos(float(had.best)), int(had.count)] if not had.is_empty() else "Not caught\nyet", 12, UiKit.CREAM)
