class_name StartScreen
extends Control
## The title screen. A looping video of the scene is the background, with a looping ambient sound, and the picture of
## Evervale is kept behind it for when the video cannot play. The menu is drawn here in code, as a plain vertical list in the
## look of docs/title_menu_reference.png: left-aligned uppercase words only (no icons, no diamonds; the old engraved icon code is
## kept behind SHOW_ICONS, off), the chosen entry glowing gold, straight on the forest (no box behind it). Invisible Buttons sit on the entries, so
## the mouse, touch and keyboard all work (hovering an entry chooses it). New Game starts a new save (asking first when there is
## one). Continue shows the save on a card first, and continues from the card. Load Game, Settings, Gallery and Credits open
## a dark gold-framed panel (scripts/ui/title_panels.gd, look in scripts/ui/title_style.gd, after docs/title_menus_reference.webp)
## over the menu; Esc or Back closes it. The cards (New Game over a save, Continue, Quit) use the same frame.

## The still picture, with the old menu buttons painted out (assets/ui/start_screen_clean.png: the buttons' area was repainted from the
## surrounding misty forest, once, offline). The original, with its baked buttons, is assets/ui/start_screen.webp and is not used.
const ART := "res://assets/ui/start_screen_clean.png"
const ART_SIZE := Vector2(1672, 941)
## The background video, in Theora (Godot plays .ogv), with no sound of its own. It loops.
const VIDEO := "res://assets/video/start_loop.ogv"
## The ambient sound that plays on this screen, looped. It stops when the screen is left.
const AMBIENT := "res://assets/audio/start_ambient.ogg"
## The ambient sound's volume, as a share of its full level.
const AMBIENT_VOLUME := 0.2
## The video fades in from black at its start and out to black at its end, so the loop joins without a cut. The fade is
## long and eased, so it lingers and feels slow rather than a cut. In seconds.
const FADE_SECONDS := 2.5
## The Evervale logo, at the top centre of the screen, with room above it.
const LOGO := "res://assets/ui/evervale_logo.webp"
## How far the logo sits below the top edge, as a share of the window height, and how big it may be.
const LOGO_TOP_SHARE := 0.05
const LOGO_MAX_WIDTH_SHARE := 0.42
const LOGO_MAX_HEIGHT_SHARE := 0.28
## Dust motes that drift over the video and under the menu.
const PARTICLE_COUNT := 48
## Soft mist bands that drift along the floor of the picture, over the video and under the menu.
const FOG_BANDS := 7
## The picture on the New Game card: the lighthouse on its cliff.
const NEW_GAME_PICTURE := ["res://assets/environments/lighthouse_front.png", Rect2(0.13, 0.09, 0.86, 0.58)]
## How long the title's own sound takes to go when a new game begins.
const AMBIENT_LEAVES := 1.2
const GAME_SCENE := "res://scenes/ExteriorHome.tscn"
const GOLD := Color("#e8c77a")
const GOLD_LIT := Color("#fff1c9")
const CREAM := Color("#f3e3c3")
## The hole of the gear icon: the forest's own dark, so it reads as a hole.
const ICON_HOLE := Color(0.03, 0.04, 0.05, 1.0)
## The chosen entry: gold-orange words and icon, with a warm glow.
const LIT := Color("#ffb04a")
const LIT_GLOW := Color(1.0, 0.55, 0.12)
## The faces tried for the words, in order: the first the device has is used. Drop a medieval display font (Cinzel, or a runic
## one such as Uncial Antiqua or MedievalSharp) into the project and name it first here for the reference's exact look.
const FONT_NAMES := ["Gabriola", "Sitka Text", "Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"]
const PANELS := preload("res://scripts/ui/title_panels.gd")
const Kit := preload("res://scripts/ui/pause_menu_kit.gd")
const Style := preload("res://scripts/ui/title_style.gd")
const Frame := preload("res://scripts/ui/title_frame.gd")
## The size each question card wants (it is made smaller to fit a small window).
const CARD_SIZES := {"new_game": Vector2(480, 440), "continue": Vector2(520, 346), "load_slot": Vector2(520, 372), "quit": Vector2(480, 312)}
## The two buttons of a card: the same size, side by side in the middle, clear of the ivy in the corners.
const CARD_BUTTON := Vector2(154, 40)
const CARD_BUTTON_GAP := 24
## The dark over the picture behind a panel or card.
const DIM_PANEL := 0.5
const DIM_QUIT := 0.72

## Where the list's entries sit before LIST_SHIFT_X, in picture pixels (x, y, width, height), top to bottom (the rows of the old baked
## buttons, kept for the vertical rhythm).
const BUTTONS := {
	"new_game": Rect2(1297, 347, 323, 67),
	"continue": Rect2(1297, 421, 323, 60),
	"load_game": Rect2(1297, 487, 323, 61),
	"settings": Rect2(1297, 552, 323, 60),
	"gallery": Rect2(1297, 618, 323, 58),
	"credits": Rect2(1297, 681, 323, 59),
	"quit": Rect2(1297, 746, 323, 58),
}
const LABELS := {
	"new_game": "New Game",
	"continue": "Continue",
	"load_game": "Load Game",
	"settings": "Settings",
	"gallery": "Gallery",
	"credits": "Credits",
	"quit": "Quit",
}
## Where, across an entry's width, the icon column is centred, where the words are centred, and how wide the words may be.
const ICON_CENTRE := 0.15
## The menu shows words only; the engraved icon code is kept, and SHOW_ICONS brings it back.
const SHOW_ICONS := false
const TEXT_CENTRE := 0.63
const TEXT_WIDTH := 0.6
## How far each plate reaches beyond the picture's button, in picture pixels (sideways, up and down).
const PLATE_GROW := Vector2(6, 3)
## The whole list is moved left by this many picture pixels, leaving clear space (about 7 % of the window width) right of the words.
const LIST_SHIFT_X := -50.0
## The list comes in with the picture, one entry after another: when the first starts, how long each takes, and how far apart they are (seconds).
const LIST_STARTS := 0.9
const LIST_TAKES := 0.7
const LIST_STEP := 0.1
## How far to the right an entry starts, in picture pixels.
const LIST_SLIDE := 36.0
## Buttons that need a save. They are dimmed until there is one. (Load Game is always on: it shows the empty slot.)
const NEEDS_SAVE := ["continue"]
## The entries that open a panel, and the panel's heading.
const PANEL_TITLES := {"load_game": "Load Game", "settings": "Settings", "gallery": "Gallery", "credits": "Credits"}

var _art: Texture2D
var _font: FontVariation
var _buttons := {}
var _confirm: Frame
var _confirm_margin: MarginContainer
var _confirm_body: VBoxContainer
var _confirm_question: Label
var _confirm_yes: Button
var _confirm_cancel: Button
## What the open question is about: "new_game", "continue" or "quit", empty when none is open.
var _confirm_kind := ""
## The save slot the Load card asks about.
var _asked_slot := 0
## What Quit does once confirmed. Empty means close the game; a test sets it to watch instead of quitting.
var quit_action := Callable()
## What Continue does once confirmed (it goes into the game). A test sets it to watch instead of changing scene.
var continue_action := Callable()
var _dim: ColorRect
var _panel: Frame
var _panel_title: Label
var _tabs: VBoxContainer
var _tab_rule: ColorRect
var _scroll: ScrollContainer
var _body: VBoxContainer
var _panel_back: Button
var _panel_reset: Button
var _panel_apply: Button
var _pager: HBoxContainer
var _pager_label: Label
var _pager_prev: Button
var _pager_next: Button
## The entry whose panel is open ("" when none), the Settings page shown ("" is the hub that lists them) and the one the hub
## describes, the Gallery's page and tab, and whether a gallery picture is shown larger.
var _panel_key := ""
var _settings_tab := ""
var _hub_tab := "gameplay"
var _gallery_tab := "illustrations"
var _gallery_page := 0
var _viewing := {}
var _video: VideoStreamPlayer
var _ambient: AudioStreamPlayer
## Set once a new game has begun: nothing on the title answers any more.
var _leaving := false
## The dust motes: each has a place (as a share of the picture), a drift, a size and a twinkle phase.
var _motes: Array = []
var _time := 0.0
var _hurried := false
var _rng := RandomNumberGenerator.new()
## The logo is drawn by this screen, between the video and the fog and dust, so the mist and the motes pass in front of it.
var _logo_texture: Texture2D
var _logo_rect := Rect2()
## The mist bands along the floor: each has a place, a size, a drift and an opacity. They share one soft texture.
var _fog_blobs: Array = []
var _fog_texture: Texture2D


func _ready() -> void:
	_art = load(ART)
	var face := SystemFont.new()
	face.font_names = PackedStringArray(FONT_NAMES)
	face.font_weight = 700
	_font = FontVariation.new()
	_font.base_font = face
	_build_buttons()
	_build_dim()
	_build_panel()
	_build_confirm()
	_build_media()
	_build_motes()
	_build_fog()
	_build_logo()
	resized.connect(_layout)
	_layout()
	# With a game to go on with, that is the choice that is lit.
	_buttons["new_game" if _buttons["continue"].disabled else "continue"].grab_focus.call_deferred()
	load("res://scripts/cast_pictures.gd").ready_in(get_tree()) # read while the title is up
	# The ending asks for the Credits page (ending_sequence.gd).
	if Engine.has_meta("evervale_open_panel"):
		_open_panel.call_deferred(str(Engine.get_meta("evervale_open_panel")))
		Engine.remove_meta("evervale_open_panel")


func _build_buttons() -> void:
	var no_box := StyleBoxEmpty.new()
	for key in BUTTONS:
		var button := Button.new()
		button.flat = true
		button.focus_mode = Control.FOCUS_ALL
		for style in ["normal", "hover", "pressed", "focus", "disabled"]:
			button.add_theme_stylebox_override(style, no_box)
		button.disabled = key in NEEDS_SAVE and not SaveSystem.has_save()
		# A dimmed entry is skipped by the arrow keys.
		if button.disabled:
			button.focus_mode = Control.FOCUS_NONE
		button.name = key
		button.pressed.connect(_on_pressed.bind(key))
		# Hovering an entry chooses it, so one entry is lit at a time whether the mouse or the keys moved last.
		button.mouse_entered.connect(func():
			if not button.disabled and button.visible:
				button.grab_focus())
		for signal_name in ["focus_entered", "focus_exited"]:
			button.connect(signal_name, queue_redraw)
		add_child(button)
		_buttons[key] = button


func _build_dim() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.62)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.visible = false
	add_child(_dim)


## The panel the Load Game, Settings, Gallery and Credits entries open, in the look of docs/title_menus_reference.webp: the dark
## ornate frame with its title plate (scripts/ui/title_style.gd), a column of tabs at the left (Settings and Gallery only), a
## scrolling body the page is built into, a pager (Gallery) and a foot with Back, and Reset and Apply on a settings page.
func _build_panel() -> void:
	_panel = Frame.new()
	_panel.name = "panel"
	_panel.visible = false
	_panel_title = _panel.title_label
	_panel_title.name = "panel_title"
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 80)
	margin.add_theme_constant_override("margin_bottom", 26)
	_panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)
	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 12)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(middle)
	_tabs = VBoxContainer.new()
	_tabs.name = "settings_tabs"
	_tabs.add_theme_constant_override("separation", 6)
	_tabs.custom_minimum_size = Vector2(180, 0)
	middle.add_child(_tabs)
	_tab_rule = ColorRect.new()
	_tab_rule.color = Style.ROW_LINE
	_tab_rule.custom_minimum_size = Vector2(1, 0)
	_tab_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_tab_rule)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(content)
	_scroll = ScrollContainer.new()
	_scroll.name = "scroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_style_scroll(_scroll)
	content.add_child(_scroll)
	_body = VBoxContainer.new()
	_body.name = "body"
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_pager = HBoxContainer.new()
	_pager.name = "pager"
	_pager.alignment = BoxContainer.ALIGNMENT_CENTER
	_pager.add_theme_constant_override("separation", 10)
	_pager.visible = false
	content.add_child(_pager)
	_pager_prev = _pager_arrow("tri_left", -1)
	_pager.add_child(_pager_prev)
	_pager_label = Style.words(_pager, "1 / 1", 22, Style.CREAM)
	_pager_label.name = "pager_label"
	_pager_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_pager_label.custom_minimum_size.x = 56
	_pager_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pager_next = _pager_arrow("tri_right", 1)
	_pager.add_child(_pager_next)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	column.add_child(foot)
	_panel_back = Style.button("BACK", "secondary", "back", 20)
	_panel_back.name = "panel_back"
	_panel_back.custom_minimum_size = Vector2(112, 38)
	_panel_back.pressed.connect(_panel_step_back)
	foot.add_child(_panel_back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	_panel_reset = Style.button("RESET", "secondary", "reset", 20)
	_panel_reset.name = "panel_reset"
	_panel_reset.custom_minimum_size = Vector2(112, 38)
	_panel_reset.pressed.connect(_on_reset)
	foot.add_child(_panel_reset)
	_panel_apply = Style.button("APPLY", "primary", "check", 20)
	_panel_apply.name = "panel_apply"
	_panel_apply.custom_minimum_size = Vector2(112, 38)
	_panel_apply.pressed.connect(_on_apply)
	foot.add_child(_panel_apply)
	add_child(_panel)


## A pager arrow: a flat button with a gold triangle.
func _pager_arrow(glyph_id: String, step: int) -> Button:
	var b := Button.new()
	b.name = "pager_prev" if step < 0 else "pager_next"
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(34, 30)
	var none := StyleBoxEmpty.new()
	for state in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, none)
	b.add_theme_stylebox_override("hover", Style.box(Color(Style.SELECT_FILL, 0.8), Color(0, 0, 0, 0), 0, 6))
	b.add_theme_stylebox_override("focus", Style.box(Color(Style.SELECT_FILL, 0.8), Style.GOLD_BRIGHT, 2, 6))
	b.draw.connect(func():
		var colour := Style.GOLD_BRIGHT if not b.disabled else Color(Style.GOLD_DIM, 0.45)
		Style.glyph(b, glyph_id, b.size / 2.0, 16.0, colour))
	b.pressed.connect(_on_pager.bind(step))
	return b


## A thin gold-brown scroll bar for the dark panel.
func _style_scroll(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	var groove := Style.box(Color(Style.GOLD_DIM, 0.15), Color(0, 0, 0, 0), 0, 4)
	groove.content_margin_left = 4
	groove.content_margin_right = 4
	bar.add_theme_stylebox_override("scroll", groove)
	bar.add_theme_stylebox_override("scroll_focus", groove)
	bar.add_theme_stylebox_override("grabber", Style.box(Color(Style.GOLD_MID, 0.7), Color(0, 0, 0, 0), 0, 4))
	bar.add_theme_stylebox_override("grabber_highlight", Style.box(Style.GOLD, Color(0, 0, 0, 0), 0, 4))
	bar.add_theme_stylebox_override("grabber_pressed", Style.box(Style.GOLD_BRIGHT, Color(0, 0, 0, 0), 0, 4))
	scroll.add_theme_constant_override("scrollbar_h_separation", 8)


## The question card (New Game over a save, Continue, Quit): the same frame, filled by _ask for the kind.
func _build_confirm() -> void:
	_confirm = Frame.new()
	_confirm.name = "confirm"
	_confirm.visible = false
	_confirm_margin = MarginContainer.new()
	_confirm_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_margin.add_theme_constant_override("margin_left", 36)
	_confirm_margin.add_theme_constant_override("margin_right", 36)
	_confirm_margin.add_theme_constant_override("margin_bottom", 42)
	_confirm.add_child(_confirm_margin)
	_confirm_body = VBoxContainer.new()
	_confirm_body.add_theme_constant_override("separation", 8)
	_confirm_margin.add_child(_confirm_body)
	add_child(_confirm)


## The looping video and the looping ambient sound. The video is not drawn by itself: _draw shows its frames in the
## picture's place, under the menu, so the menu stays on top.
func _build_media() -> void:
	_video = VideoStreamPlayer.new()
	_video.stream = load(VIDEO)
	_video.loop = true
	_video.visible = false
	add_child(_video)
	_video.play()
	var sound: AudioStreamOggVorbis = load(AMBIENT)
	sound.loop = true
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = sound
	_ambient.bus = &"Music"
	_ambient.volume_linear = AMBIENT_VOLUME
	add_child(_ambient)
	_ambient.play()


func _build_motes() -> void:
	_rng.randomize()
	for i in PARTICLE_COUNT:
		_motes.append(_new_mote(_rng, true))


## A mote with a random place, drifting slowly upward. When `anywhere` is false it starts at the bottom edge instead.
func _new_mote(rng: RandomNumberGenerator, anywhere: bool) -> Dictionary:
	var y := rng.randf() if anywhere else 1.0 + rng.randf() * 0.05
	return {
		"pos": Vector2(rng.randf(), y),
		"drift": Vector2(rng.randf_range(-0.004, 0.004), rng.randf_range(-0.03, -0.012)),
		"size": rng.randf_range(2.0, 3.8),
		"phase": rng.randf() * TAU,
	}


## How opaque the black over the video is, from 0 (none) to 1 (fully black), at a point in the video. It is black at the
## very start and the very end, so the loop goes black and comes back without a cut. `length` is the video's length.
static func fade_for(position: float, length: float) -> float:
	if length <= 0.0:
		return 0.0
	var fade := minf(FADE_SECONDS, length * 0.5)
	if position < fade:
		return 1.0 - _ease_in_out(position / fade)
	if position > length - fade:
		return _ease_in_out((position - (length - fade)) / fade)
	return 0.0


## A smooth curve from 0 to 1, slow at both ends, so the fade starts and ends gently.
static func _ease_in_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


## The fade now, while the video plays. Nothing to fade when the video is not playing.
func _fade_alpha() -> float:
	if _video == null or not _video.is_playing():
		return 0.0
	return fade_for(_video.stream_position, _video.get_stream_length())


## The frame to show behind the menu: the video's current frame while it plays, otherwise the still picture.
func _frame() -> Texture2D:
	if _video and _video.get_video_texture() != null:
		return _video.get_video_texture()
	return _art


func _process(delta: float) -> void:
	# The video and the motes change every frame, so the screen is drawn again each frame.
	_time += delta
	for mote in _motes:
		mote.pos += mote.drift * delta
		mote.pos.x = wrapf(mote.pos.x, 0.0, 1.0)
		if mote.pos.y < -0.02:
			mote.merge(_new_mote(_rng, false), true)
	queue_redraw()


## The dust motes over the picture, under the menu. Each twinkles, and they all fade out with the video's black.
## The logo, blended into the picture: it fades with the video, has a soft dark shadow that lifts it off the forest, and a faint
## warm glow around its edge.
func _draw_logo(share: float) -> void:
	if _logo_texture == null or share <= 0.0:
		return
	var shadow := Rect2(_logo_rect.position + Vector2(0, 5), _logo_rect.size)
	draw_texture_rect(_logo_texture, shadow.grow(3.0), false, Color(0, 0, 0, 0.5 * share))
	draw_texture_rect(_logo_texture, _logo_rect.grow(5.0), false, Color(1.0, 0.8, 0.5, 0.14 * share))
	draw_texture_rect(_logo_texture, _logo_rect, false, Color(1, 1, 1, share))


func _build_fog() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 128
	_fog_texture = texture
	for i in FOG_BANDS:
		_fog_blobs.append({
			"x": _rng.randf(),
			"y": _rng.randf_range(0.78, 0.98),
			"width": _rng.randf_range(0.35, 0.6),
			"height": _rng.randf_range(0.14, 0.24),
			"drift": _rng.randf_range(0.012, 0.03) * (1.0 if _rng.randf() > 0.5 else -1.0),
			"alpha": _rng.randf_range(0.22, 0.34),
		})


## The mist along the floor. Each band drifts sideways, and wraps just beyond the picture's edges so it never pops.
func _draw_fog(art: Rect2, visible_share: float) -> void:
	for blob in _fog_blobs:
		var x: float = wrapf(blob.x + blob.drift * _time, -0.3, 1.3)
		var size := Vector2(blob.width * art.size.x, blob.height * art.size.y)
		var centre := art.position + Vector2(x * art.size.x, blob.y * art.size.y)
		draw_texture_rect(_fog_texture, Rect2(centre - size * 0.5, size), false, Color(0.78, 0.82, 0.9, blob.alpha * visible_share))


func _draw_motes(art: Rect2, k: float, visible_share: float) -> void:
	for mote in _motes:
		var at := art.position + Vector2(mote.pos.x * art.size.x, mote.pos.y * art.size.y)
		var twinkle := 0.5 + 0.5 * sin(_time * 1.3 + mote.phase)
		var alpha: float = (0.25 + 0.45 * twinkle) * visible_share
		draw_circle(at, mote.size * k * 3.0, Color(1.0, 0.85, 0.55, alpha * 0.16))
		draw_circle(at, mote.size * k, Color(1.0, 0.93, 0.75, alpha))


## The picture fills the window and keeps its shape. A window narrower than the picture shows its right
## side, where the menu is.
func _art_rect() -> Rect2:
	var scale := maxf(size.x / ART_SIZE.x, size.y / ART_SIZE.y)
	var drawn := ART_SIZE * scale
	return Rect2(Vector2(size.x - drawn.x, (size.y - drawn.y) / 2.0), drawn)


## A rectangle of the picture, converted to window coordinates.
func _to_window(src: Rect2, art: Rect2) -> Rect2:
	var scale := art.size.x / ART_SIZE.x
	return Rect2(art.position + src.position * scale, src.size * scale)


## The window rectangle of a button's plate. The invisible Button has the same rectangle.
func _plate(key: String, art: Rect2) -> Rect2:
	var rect := _to_window(BUTTONS[key].grow_individual(PLATE_GROW.x, PLATE_GROW.y, PLATE_GROW.x, PLATE_GROW.y), art)
	rect.position.x += LIST_SHIFT_X * art.size.x / ART_SIZE.x
	return rect


## The logo picture, added above the background and the menu's plates have no room at the top centre, so it sits clear.
func _build_logo() -> void:
	_logo_texture = load(LOGO)


## The logo at the top centre, as large as its share of the window allows, keeping its shape.
func _place_logo() -> void:
	if _logo_texture == null:
		return
	var aspect: float = _logo_texture.get_width() / float(_logo_texture.get_height())
	var width := minf(size.x * LOGO_MAX_WIDTH_SHARE, size.y * LOGO_MAX_HEIGHT_SHARE * aspect)
	var height := width / aspect
	_logo_rect = Rect2(Vector2((size.x - width) / 2.0, size.y * LOGO_TOP_SHARE), Vector2(width, height))


func _layout() -> void:
	_place_logo()
	var art := _art_rect()
	for key in BUTTONS:
		var rect := _plate(key, art)
		_buttons[key].position = rect.position
		_buttons[key].size = rect.size
	var panel_size := Vector2(minf(size.x - 24.0, 740.0), minf(size.y - 12.0, 430.0))
	_panel.size = panel_size
	_panel.position = ((size - panel_size) / 2.0).floor()
	_tabs.custom_minimum_size.x = clampf(panel_size.x * 0.26, 100.0, 190.0)
	_place_confirm()
	queue_redraw()


## The question card, at the size its kind wants (smaller in a small window), in the middle.
func _place_confirm() -> void:
	var want: Vector2 = CARD_SIZES.get(_confirm_kind if _confirm_kind != "" else "quit", CARD_SIZES["quit"])
	var card := Vector2(minf(want.x, size.x - 24.0), minf(want.y, size.y - 12.0))
	_confirm.size = card
	_confirm.position = ((size - card) / 2.0).floor()


## Whether a panel or a question is over the menu (the logo and the list are then left undrawn).
func _overlay_open() -> bool:
	return _panel.visible or _confirm.visible


func _draw() -> void:
	if _art == null:
		return
	var art := _art_rect()
	draw_texture_rect(_frame(), art, false)
	var k := art.size.x / ART_SIZE.x
	var fade := _fade_alpha()
	if fade > 0.0:
		draw_rect(art, Color(0, 0, 0, fade))
	# With a panel or a question open, the picture shows alone behind it, as in the reference.
	var overlay := _overlay_open()
	if not overlay:
		_draw_logo(1.0 - fade)
	_draw_fog(art, 1.0 - fade)
	_draw_motes(art, k, 1.0 - fade)
	if overlay:
		return
	var keys := BUTTONS.keys()
	for i in keys.size():
		var share := list_share(i)
		if share > 0.0:
			var rect := _plate(keys[i], art)
			rect.position.x += (1.0 - share) * LIST_SLIDE * k
			_draw_entry(keys[i], rect, k, share)
	_draw_version(k)


## How far entry i has come in, from 0 to 1. Any key or click brings them all in at once.
func list_share(i: int) -> float:
	return 1.0 if _hurried else _ease_in_out((_time - LIST_STARTS - i * LIST_STEP) / LIST_TAKES)


## The version, small, in the bottom right corner.
func _draw_version(k: float) -> void:
	var text := "Version " + str(ProjectSettings.get_setting("application/config/version", ""))
	var font_size := maxi(13, roundi(22 * k))
	_font.spacing_glyph = 1
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := size - Vector2(wide + 14.0, 12.0)
	var share := list_share(BUTTONS.size())
	draw_string(_font, at + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.7 * share))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(CREAM, 0.6 * share))


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		_hurried = true


## The small diamond between two entries, in the middle of the words' column.
func _draw_diamond(upper: String, lower: String, art: Rect2, k: float) -> void:
	var a := _plate(upper, art)
	var b := _plate(lower, art)
	var at := Vector2(a.position.x + a.size.x * TEXT_CENTRE, (a.get_center().y + b.get_center().y) / 2.0)
	var r := maxf(2.0, 4.5 * k)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), Color(CREAM, 0.4))


## One entry: its icon in the left column, its words centred in the right, gold and glowing when it is the chosen one.
func _draw_entry(key: String, rect: Rect2, k: float, share := 1.0) -> void:
	var button: Button = _buttons[key]
	var enabled := not button.disabled
	var lit := enabled and button.has_focus()
	var ink := LIT if lit else CREAM
	if not enabled:
		ink = Color(CREAM, 0.36)
	ink.a *= share
	var icon_size := rect.size.y * 0.74
	var icon_centre := Vector2(rect.position.x + rect.size.x * ICON_CENTRE, rect.get_center().y)
	var text := str(LABELS[key]).to_upper()
	# The words are as large as the row allows, and shrink to fit the column.
	var font_size := roundi(rect.size.y * 0.5)
	var column_width := rect.size.x * TEXT_WIDTH
	_font.spacing_glyph = maxi(1, roundi(font_size * 0.07))
	while font_size > 8 and _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > column_width:
		font_size -= 1
		_font.spacing_glyph = maxi(1, roundi(font_size * 0.07))
	var text_left := rect.position.x + rect.size.x * TEXT_CENTRE - column_width / 2.0
	var baseline := Vector2(text_left, rect.get_center().y + font_size * 0.35)
	if lit:
		# A soft warm glow behind the icon and the words.
		var halo := Vector2(rect.size.x * 0.62, rect.size.y * 1.25)
		draw_texture_rect(_fog_texture, Rect2(Vector2(rect.position.x + rect.size.x * 0.28, rect.get_center().y - halo.y / 2.0), halo), false, Color(LIT_GLOW, 0.3 * share))
		for step in 8:
			var around := Vector2.from_angle(TAU * step / 8.0) * maxf(2.0, 4.0 * k)
			draw_string(_font, baseline + around, text, HORIZONTAL_ALIGNMENT_LEFT, column_width, font_size, Color(LIT_GLOW, 0.2 * share))
		if SHOW_ICONS:
			_draw_icon(key, icon_centre, icon_size * 1.12, Color(LIT_GLOW, 0.3), k)
	# With no box behind the list, a soft dark shadow keeps the words and icon readable on the forest.
	var drop := Vector2(1.0, 1.5) * maxf(1.0, k * 1.6)
	var shadow := Color(0, 0, 0, (0.7 if enabled else 0.4) * share)
	if SHOW_ICONS:
		_draw_icon(key, icon_centre + drop, icon_size, shadow, k)
	draw_string(_font, baseline + drop, text, HORIZONTAL_ALIGNMENT_LEFT, column_width, font_size, shadow)
	if SHOW_ICONS:
		_draw_icon(key, icon_centre, icon_size, ink, k)
	draw_string(_font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, column_width, font_size, ink)


## One engraved medallion per entry: a double ring with four small diamonds, and a detailed glyph inside it.
## Fine lines are "cut" into the glyph in the dark ink; the soft glow pass (a faint colour) has no cuts.
func _draw_icon(key: String, c: Vector2, s: float, color: Color, k: float) -> void:
	var w := maxf(1.2, 1.6 * k)
	var cut := ICON_HOLE if color.a > 0.31 else Color(0, 0, 0, 0)
	_icon_medallion(c, s, color, w)
	var g := s * 0.6
	match key:
		"new_game":
			_icon_feather(c, g, color, cut, w)
		"continue":
			_icon_book(c, g, color, cut, w)
		"load_game":
			_icon_scroll(c, g, color, cut, w)
		"settings":
			_icon_gear(c, g, color, cut, w)
		"gallery":
			_icon_picture(c, g, color, cut, w)
		"credits":
			_icon_people(c, g * 1.15, color)
		"quit":
			_icon_door(c, g, color, cut, w)


## The ring around every glyph: an outer line, a thinner inner line, four diamonds on the compass points and four dots between them.
func _icon_medallion(c: Vector2, s: float, color: Color, w: float) -> void:
	draw_arc(c, s * 0.5, 0.0, TAU, 48, color, w * 1.3, true)
	draw_arc(c, s * 0.43, 0.0, TAU, 48, Color(color, color.a * 0.55), maxf(1.0, w * 0.6), true)
	var r := maxf(1.8, s * 0.05)
	for i in 4:
		var at := c + Vector2.from_angle(TAU * i / 4.0) * s * 0.5
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), color)
	for i in 4:
		draw_circle(c + Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * s * 0.5, maxf(1.0, r * 0.45), Color(color, color.a * 0.8))


## A quill feather: a pointed vane leaning up and right, a cut spine, cut barbs along it, and the quill out of the lower left.
func _icon_feather(c: Vector2, g: float, color: Color, cut: Color, w: float) -> void:
	var lean := -PI / 4.0
	var half_length := g * 0.5
	var half_width := g * 0.19
	var shift := Vector2(half_length * 0.2, 0.0)
	var vane := PackedVector2Array()
	for i in 28:
		var t := TAU * i / 28.0
		vane.append(c + (Vector2(cos(t) * half_length, sin(t) * half_width * (1.0 - 0.3 * cos(t))) + shift).rotated(lean))
	draw_colored_polygon(vane, color)
	draw_line(c + (Vector2(-half_length * 1.0, 0) + shift).rotated(lean), c + (Vector2(-half_length * 1.5, 0) + shift).rotated(lean), color, w * 1.4)
	draw_line(c + (Vector2(-half_length * 0.9, 0) + shift).rotated(lean), c + (Vector2(half_length * 0.92, 0) + shift).rotated(lean), cut, maxf(1.0, w * 0.7))
	for u in [-0.55, -0.2, 0.15, 0.5]:
		var from: Vector2 = Vector2(half_length * u, 0) + shift
		for side in [-1.0, 1.0]:
			draw_line(c + from.rotated(lean), c + (from + Vector2(half_length * 0.22, half_width * 0.75 * side)).rotated(lean), cut, maxf(1.0, w * 0.5))


## An open book: two curved pages, a cut spine, lines of writing, and a ribbon hanging from the bottom.
func _icon_book(c: Vector2, g: float, color: Color, cut: Color, w: float) -> void:
	var h := g * 0.5
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(side * 0.04 * h, -0.5 * h),
			c + Vector2(side * 0.5 * h, -0.72 * h),
			c + Vector2(side * 1.0 * h, -0.5 * h),
			c + Vector2(side * 1.0 * h, 0.5 * h),
			c + Vector2(side * 0.5 * h, 0.3 * h),
			c + Vector2(side * 0.04 * h, 0.5 * h),
		]), color)
		for row in 3:
			var y: float = -0.28 * h + row * 0.2 * h
			draw_line(c + Vector2(side * 0.2 * h, y + 0.04 * h), c + Vector2(side * 0.82 * h, y), cut, maxf(1.0, w * 0.5))
	draw_line(c + Vector2(0, -0.5 * h), c + Vector2(0, 0.5 * h), cut, maxf(1.0, w * 0.7))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0.1 * h, 0.5 * h), c + Vector2(0.3 * h, 0.5 * h), c + Vector2(0.3 * h, 0.98 * h), c + Vector2(0.2 * h, 0.85 * h), c + Vector2(0.1 * h, 0.98 * h)]), color)


## A parchment scroll: a body with a rolled bar and knobbed ends at the top and the bottom, and lines of writing.
func _icon_scroll(c: Vector2, g: float, color: Color, cut: Color, w: float) -> void:
	var h := g * 0.5
	draw_rect(Rect2(c + Vector2(-0.7 * h, -0.62 * h), Vector2(1.4 * h, 1.24 * h)), color, true)
	for end in [-1.0, 1.0]:
		var y: float = end * 0.66 * h
		draw_line(c + Vector2(-0.95 * h, y), c + Vector2(0.95 * h, y), color, h * 0.3)
		for x in [-1.0, 1.0]:
			draw_circle(c + Vector2(x * 0.95 * h, y), h * 0.2, color)
			draw_circle(c + Vector2(x * 0.95 * h, y), h * 0.07, cut)
	for row in 4:
		var y2 := -0.38 * h + row * 0.25 * h
		var reach := 0.5 if row == 3 else 0.5
		draw_line(c + Vector2(-reach * h, y2), c + Vector2((0.5 if row < 3 else 0.1) * h, y2), cut, maxf(1.0, w * 0.55))


## A cog: a ring with eight teeth, a cut ring inside it and a round hub.
func _icon_gear(c: Vector2, g: float, color: Color, cut: Color, w: float) -> void:
	draw_circle(c, g * 0.33, color)
	for i in 8:
		var direction := Vector2.from_angle(TAU * i / 8.0 + PI / 8.0)
		draw_line(c + direction * g * 0.3, c + direction * g * 0.5, color, g * 0.2)
	draw_arc(c, g * 0.23, 0.0, TAU, 28, cut, maxf(1.0, w * 0.6), true)
	draw_circle(c, g * 0.13, cut)
	draw_circle(c, g * 0.06, color)


## A framed picture: a double frame with a dot at every corner, a sun and two peaks inside.
func _icon_picture(c: Vector2, g: float, color: Color, cut: Color, w: float) -> void:
	var h := g * 0.5
	var outer := Rect2(c - Vector2(h, 0.78 * h), Vector2(2.0 * h, 1.56 * h))
	draw_rect(outer, color, false, w * 1.5)
	var inner := outer.grow(-h * 0.2)
	draw_rect(inner, Color(color, color.a * 0.6), false, maxf(1.0, w * 0.6))
	draw_colored_polygon(PackedVector2Array([
		inner.position + Vector2(0.0, inner.size.y),
		inner.position + Vector2(inner.size.x * 0.32, inner.size.y * 0.38),
		inner.position + Vector2(inner.size.x * 0.52, inner.size.y * 0.68),
		inner.position + Vector2(inner.size.x * 0.68, inner.size.y * 0.5),
		inner.position + Vector2(inner.size.x, inner.size.y),
	]), color)
	draw_circle(inner.position + Vector2(inner.size.x * 0.76, inner.size.y * 0.24), h * 0.14, color)
	draw_line(inner.position + Vector2(inner.size.x * 0.32, inner.size.y * 0.38), inner.position + Vector2(inner.size.x * 0.32, inner.size.y * 0.58), cut, maxf(1.0, w * 0.5))
	for corner in [outer.position, outer.position + Vector2(outer.size.x, 0), outer.position + Vector2(0, outer.size.y), outer.end]:
		draw_circle(corner, maxf(1.2, h * 0.09), color)


## Three people: two smaller behind, one in front.
func _icon_people(c: Vector2, s: float, color: Color) -> void:
	for person in [[-0.3, 0.02, 0.1], [0.3, 0.02, 0.1], [0.0, -0.08, 0.13]]:
		var x: float = person[0] * s
		var head: float = person[2] * s
		var top: float = person[1] * s
		draw_circle(c + Vector2(x, top - head * 1.1), head, color)
		var body := PackedVector2Array()
		for i in 13:
			var t := PI + PI * i / 12.0
			body.append(c + Vector2(x + cos(t) * head * 1.9, top + head * 0.1 + head * 1.9 * (1.0 + sin(t))))
		draw_colored_polygon(body, color)


## An arched door standing on a step: split panels, a cut keyhole-handle, and a cut arch line inside.
func _icon_door(c: Vector2, g: float, color: Color, cut: Color, w: float) -> void:
	var h := g * 0.5
	var arch := c + Vector2(0, -0.1 * h)
	var body := PackedVector2Array([c + Vector2(-0.58 * h, 0.82 * h)])
	for i in 15:
		body.append(arch + Vector2.from_angle(PI + PI * i / 14.0) * 0.58 * h)
	body.append(c + Vector2(0.58 * h, 0.82 * h))
	draw_colored_polygon(body, color)
	draw_line(c + Vector2(-0.9 * h, 0.9 * h), c + Vector2(0.9 * h, 0.9 * h), color, maxf(1.5, w * 1.3))
	draw_line(c + Vector2(0, -0.66 * h), c + Vector2(0, 0.82 * h), cut, maxf(1.0, w * 0.6))
	draw_arc(arch + Vector2(0, 0.06 * h), 0.4 * h, PI, TAU, 14, cut, maxf(1.0, w * 0.5), true)
	draw_circle(c + Vector2(0.2 * h, 0.3 * h), h * 0.07, cut)
	draw_circle(c + Vector2(-0.2 * h, 0.3 * h), h * 0.07, cut)


func _unhandled_input(event: InputEvent) -> void:
	# Up and Down scroll a long page (Credits, Controls) when the keyboard has nothing else to move to.
	if _panel.visible and (event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up")):
		_scroll.scroll_vertical += 48 if event.is_action_pressed("ui_down") else -48
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("ui_cancel"):
		return
	if _confirm.visible:
		_hide_confirm()
	elif _panel.visible:
		_panel_step_back()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_pressed(key: String) -> void:
	match key:
		"new_game":
			if SaveSystem.has_save():
				_ask("new_game")
			else:
				_start_new_game()
		"continue":
			_ask("continue")
		"quit":
			_ask("quit")
		_:
			_open_panel(key)


## The title goes black under the sound of a new game, and the first scene appears on its chord (scripts/ui/story_curtain.gd).
func _start_new_game() -> void:
	if _leaving:
		return
	SaveSystem.start_new_game()
	_leave()
	get_node("/root/Music").begin_story()
	get_tree().root.add_child(load("res://scripts/ui/story_curtain.gd").new(GAME_SCENE))


## The list is dead from here on (what comes over the title takes the clicks), and its sound goes.
func _leave() -> void:
	_leaving = true
	_set_menu_live(false)
	set_process_input(false)
	set_process_unhandled_input(false)
	if _ambient != null:
		create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(_ambient, "volume_linear", 0.0, AMBIENT_LEAVES)


## The Continue card's Continue: goes into the game with the save that was loaded when the game started.
func _continue_game() -> void:
	if continue_action.is_valid():
		continue_action.call()
	else:
		_open_saved_game()


## A Load button of the Load Game panel. A slot becomes the main save, so it asks first when the autosave holds something else.
func _load_pressed(slot: int) -> void:
	var latest := SaveSystem.read_slot(0)
	if slot == 0 or latest.is_empty() or latest == SaveSystem.read_slot(slot):
		_load_saved_game(slot)
		return
	_asked_slot = slot
	_close_panel()
	_ask("load_slot")


func _load_saved_game(slot: int) -> void:
	if not _leaving and SaveSystem.load_slot(slot):
		_open_saved_game()


## Into the game that is loaded, where he left it, behind the loading screen.
func _open_saved_game() -> void:
	if _leaving:
		return
	_leave()
	if _ambient != null:
		_ambient.process_mode = Node.PROCESS_MODE_ALWAYS # the loading screen stops everything else here
	get_tree().root.add_child(load("res://scripts/ui/loading_screen.gd").new(SaveSystem.resume_scene()))


# --- The cards (New Game over a save, Continue, Quit) -----------------------------------------------------------------------

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## A line of words on a card: centred, wrapping.
func _card_words(text: String, font_size: int, colour: Color) -> Label:
	var label := Style.words(_confirm_body, text, font_size, colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = 60
	return label


func _ask(kind: String) -> void:
	_confirm_kind = kind
	_clear_children(_confirm_body)
	var quitting := kind == "quit"
	_confirm.set_crest("power" if quitting else "tree", 80.0 if quitting else 44.0)
	_confirm.set_title({"new_game": "New Game", "continue": "Continue", "quit": "Quit Game", "load_slot": "Load Game"}[kind])
	_confirm_margin.add_theme_constant_override("margin_top", 120 if quitting else 80)
	match kind:
		"new_game":
			var picture := PANELS.framed(Kit.crop(NEW_GAME_PICTURE[0], NEW_GAME_PICTURE[1], 1080), Vector2(60, 150))
			picture.name = "card_picture"
			picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
			_confirm_body.add_child(picture)
			_confirm_question = _card_words("Begin a new life in Evervale?", 30, Style.CREAM)
			_card_words("Your story of new beginnings, community, and discovery awaits.\nYour autosave will be replaced. Your save slots are kept.", 19, Style.CREAM_SOFT).name = "card_note"
		"continue":
			_confirm_question = _card_words("Continue from your last save?", 28, Style.CREAM)
			_confirm_body.add_child(_save_summary_card())
		"load_slot":
			_confirm_question = _card_words("Load slot %d?" % _asked_slot, 28, Style.CREAM)
			_confirm_body.add_child(_save_summary_card(_asked_slot))
			_card_words("Your autosave will be replaced.", 19, Style.CREAM_SOFT).name = "card_note"
		_:
			var rule := Style.rule(_confirm_body)
			rule.custom_minimum_size.y = 1
			_confirm_question = _card_words("Are you sure you want to quit?", 26, Style.CREAM)
			_card_words("Any unsaved progress will be lost.", 22, Style.CREAM_SOFT).name = "card_note"
	_confirm_question.name = "card_question"
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size.y = 4
	_confirm_body.add_child(spacer)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", CARD_BUTTON_GAP)
	_confirm_body.add_child(row)
	_confirm_cancel = Style.button("BACK" if kind == "new_game" else "CANCEL", "secondary", "back" if kind == "new_game" else "x", 20)
	_confirm_cancel.name = "card_cancel"
	_confirm_cancel.custom_minimum_size = CARD_BUTTON
	_confirm_cancel.pressed.connect(_hide_confirm)
	row.add_child(_confirm_cancel)
	_confirm_yes = Style.button({"new_game": "BEGIN", "continue": "CONTINUE", "quit": "QUIT", "load_slot": "LOAD"}[kind], "primary",
		{"new_game": "", "continue": "play", "quit": "power", "load_slot": "play"}[kind], 20)
	_confirm_yes.name = "card_yes"
	_confirm_yes.custom_minimum_size = CARD_BUTTON
	_confirm_yes.pressed.connect(_confirmed)
	row.add_child(_confirm_yes)
	_place_confirm()
	_confirm.visible = true
	_dim.color = Color(0, 0, 0, DIM_QUIT if quitting else DIM_PANEL)
	_dim.material = null
	_dim.visible = true
	_set_menu_live(false)
	queue_redraw()
	# Cancel has the keyboard, except on Continue, where the one thing to do is to continue.
	_focus_if_alive.call_deferred(_confirm_yes if kind == "continue" else _confirm_cancel)


## Puts the keyboard on a control, unless a newer card or page has already replaced it.
func _focus_if_alive(control: Control) -> void:
	if is_instance_valid(control) and control.is_inside_tree() and control.is_visible_in_tree():
		control.grab_focus()


## The save as a small card: its picture, the chapter, the place and day, and the date and time it was saved. The save has no
## play-time count, so none is shown.
func _save_summary_card(slot := 0) -> Control:
	var saved := PANELS.Facts.saved_state(slot)
	var card := PanelContainer.new()
	card.name = "continue_card"
	var style := Style.box(Style.PANEL_DEEP, Style.GOLD_DIM, 2, 8)
	style.set_content_margin_all(10)
	card.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var info := PANELS.Facts.summary(saved)
	var picture := PANELS.Facts.picture_of_place(str(saved.get("current_location", "home")))
	var thumb := PANELS.framed(Kit.crop(picture[0], picture[1], 400), Vector2(120, 80))
	thumb.get_child(0).name = "continue_picture"
	row.add_child(thumb)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(text)
	var when := PANELS.Facts.date_and_time(PANELS.Facts.saved_at(slot))
	for line in [[str(info.chapter), 26, Style.CREAM, "continue_chapter"], ["%s  ·  Day %d" % [info.place, info.day], 22, Style.CREAM, "continue_place"],
			["%s   %s" % [when[0], when[1]], 20, Style.CREAM_SOFT, "continue_time"]]:
		var label := Style.words(text, line[0], line[1], line[2])
		label.name = line[3]
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = true
		label.custom_minimum_size.x = 60
	return card


func _confirmed() -> void:
	var kind := _confirm_kind
	_hide_confirm()
	if kind == "new_game":
		_start_new_game()
	elif kind == "continue":
		_continue_game()
	elif kind == "load_slot":
		_load_saved_game(_asked_slot)
	elif kind == "quit":
		if quit_action.is_valid():
			quit_action.call()
		else:
			get_tree().quit()


func _hide_confirm() -> void:
	var kind := _confirm_kind
	_confirm.visible = false
	_confirm_kind = ""
	_dim.visible = _panel.visible
	_dim.material = null
	_dim.color = Color(0, 0, 0, DIM_PANEL)
	if not _panel.visible:
		_set_menu_live(true)
		_buttons[kind if _buttons.has(kind) else "new_game"].grab_focus()
	if kind == "load_slot": # back to the list of saves it was asked from
		_open_panel("load_game")
	queue_redraw()


## The entries take the mouse and the keys only while no panel or question is over them.
func _set_menu_live(on: bool) -> void:
	for key in _buttons:
		_buttons[key].visible = on


# --- The panels (Load Game, Settings, Gallery, Credits) ---------------------------------------------------------------------

func _open_panel(key: String) -> void:
	_panel_key = key
	_viewing = {}
	_settings_tab = ""
	_hub_tab = "gameplay"
	_gallery_tab = "illustrations"
	_gallery_page = 0
	_panel.visible = true
	_dim.visible = true
	_dim.color = Color(0, 0, 0, DIM_PANEL)
	_set_menu_live(false)
	_fill_panel()
	queue_redraw()


func _close_panel() -> void:
	var key := _panel_key
	_panel_key = ""
	_viewing = {}
	_panel.visible = false
	_dim.visible = _confirm.visible
	_set_menu_live(true)
	if _buttons.has(key):
		_buttons[key].grab_focus()
	queue_redraw()


## Back: from a picture shown larger to the gallery, from a settings page to the Settings hub, otherwise out of the panel.
func _panel_step_back() -> void:
	if not _viewing.is_empty():
		_viewing = {}
		_fill_panel()
	elif _panel_key == "settings" and _settings_tab != "":
		_hub_tab = _settings_tab
		_settings_tab = ""
		_fill_panel()
	else:
		_close_panel()


func _on_settings_tab(tab: String) -> void:
	_settings_tab = tab
	_fill_panel()


func _on_gallery_tab(tab: String) -> void:
	_gallery_tab = tab
	_gallery_page = 0
	_viewing = {}
	_fill_panel()


func _on_pager(step: int) -> void:
	_gallery_page += step
	_fill_panel()


## Apply on a settings page: each setting already took effect when it was changed; this keeps them all and returns to the hub.
func _on_apply() -> void:
	PANELS.apply_settings()
	_panel_step_back()


## Reset on a settings page: the page's settings go back to their defaults, which are kept.
func _on_reset() -> void:
	PANELS.reset_page(_settings_tab)
	_fill_panel()


## Fills the column of tabs from [id, label, glyph, ...] entries; `current` is the chosen one ("" when none, in the hub).
func _set_tabs(entries: Array, current: String, on_press: Callable) -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	for entry in entries:
		var tab := Style.button(str(entry[1]), "tab", str(entry[2]), 22)
		tab.name = "tab_" + str(entry[0])
		tab.custom_minimum_size = Vector2(0, 42)
		tab.pressed.connect(on_press.bind(str(entry[0])))
		_tabs.add_child(tab)
		Style.set_selected(tab, str(entry[0]) == current)
		if current == "" and _panel_key == "settings":
			# In the hub, the tab the keyboard or the mouse is on is the one described on the right.
			tab.focus_entered.connect(_hub_preview.bind(str(entry[0])))
			tab.mouse_entered.connect(tab.grab_focus)


func _hub_preview(tab: String) -> void:
	if _panel_key != "settings" or _settings_tab != "" or tab == _hub_tab:
		return
	_hub_tab = tab
	PANELS.hub_page(_body, tab)


## Builds the open page into the panel, and puts the keyboard on its first control.
func _fill_panel() -> void:
	var kept := ""
	var holder := get_viewport().gui_get_focus_owner()
	if holder != null and _panel.is_ancestor_of(holder):
		kept = str(holder.name)
	var title: String = PANEL_TITLES.get(_panel_key, "")
	var tabbed := false
	var first: Control = null
	_panel_back.text = "BACK TO GALLERY" if not _viewing.is_empty() else "BACK"
	_panel_reset.visible = false
	_panel_apply.visible = false
	_pager.visible = false
	match _panel_key:
		"load_game":
			var load: Button = PANELS.load_page(_body, _load_pressed)
			first = load if load != null else _panel_back
		"settings":
			tabbed = true
			if _settings_tab == "":
				_set_tabs(PANELS.SETTINGS_TABS, "", _on_settings_tab)
				PANELS.hub_page(_body, _hub_tab)
				first = _tabs.get_node("tab_" + _hub_tab)
			else:
				title = str(PANELS.tab_info(_settings_tab)[1])
				_set_tabs(PANELS.SETTINGS_TABS, _settings_tab, _on_settings_tab)
				PANELS.settings_page(_body, _settings_tab, _fill_panel)
				_panel_reset.visible = PANELS.page_has_settings(_settings_tab)
				_panel_apply.visible = _panel_reset.visible
				first = _tabs.get_node("tab_" + _settings_tab)
		"gallery":
			if _viewing.is_empty():
				tabbed = true
				_set_tabs(PANELS.GALLERY_TABS, _gallery_tab, _on_gallery_tab)
				var found: Array = PANELS.gallery_tab_items(PANELS.gallery_items(SaveSystem.state), _gallery_tab)
				var pages: int = PANELS.gallery_pages(found.size())
				_gallery_page = clampi(_gallery_page, 0, pages - 1)
				var shown := found.slice(_gallery_page * PANELS.PER_PAGE, (_gallery_page + 1) * PANELS.PER_PAGE)
				first = PANELS.gallery_page(_body, shown, _open_viewer, _gallery_tab)
				if not found.is_empty():
					_pager.visible = true
					_pager_label.text = "%d / %d" % [_gallery_page + 1, pages]
					_pager_prev.disabled = _gallery_page <= 0
					_pager_next.disabled = _gallery_page >= pages - 1
					_pager_prev.queue_redraw()
					_pager_next.queue_redraw()
				if first == null:
					first = _tabs.get_node("tab_" + _gallery_tab)
			else:
				PANELS.viewer_page(_body, _viewing)
				first = _panel_back
		"credits":
			PANELS.credits_page(_body)
			first = _panel_back
	_panel.set_title(title)
	_tabs.visible = tabbed
	_tab_rule.visible = tabbed
	_scroll.scroll_vertical = 0
	# A page rebuilt in place (a window size, Fullscreen) keeps the keyboard on the control the player was using.
	_focus_after_build.call_deferred(first, kept)


func _focus_after_build(first: Control, kept: String) -> void:
	if not _panel.visible:
		return
	var target: Control = null
	if kept != "":
		target = _panel.find_child(kept, true, false) as Control
	if target == null or not target.is_visible_in_tree() or target.focus_mode == Control.FOCUS_NONE or (target is Button and (target as Button).disabled):
		target = first
	if target != null and is_instance_valid(target):
		target.grab_focus()


func _open_viewer(item: Dictionary) -> void:
	_viewing = item
	_fill_panel()
