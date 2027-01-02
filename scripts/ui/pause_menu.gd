extends Control
## The pause and navigation menu. The frame picture (assets/ui/pause_frame.webp) is the only background: a dark leather page at
## the left, a parchment page at the right. Every word, button, list and slider is its own node over the picture.
##
## At the root the left page holds the EVERVALE logo, the chapter, and seven buttons: Resume, Journal, Inventory, Map, Game
## Management, Settings and Leave Game; the right page shows a pinned photograph of where the player is and the current
## objective. Choosing a section drills down: the left page is replaced by that section (its icon and name, a flourish, its
## sub-items, a discreet "< Back" at the foot) and the right page shows the chosen sub-item:
##   Journal: Story, Missions, Discoveries, Notes.          Inventory: All Items, Key Items, Documents, Clues, Personal.
##   Map: World Map, Area Map.                               Game Management: Save Game, Load Game.
##   Settings: Audio, Graphics, Controls, Gameplay.         Leave Game: Main Menu, Exit Game.
## The chosen sub-item is a gold pill; the others are dark leather.
##
## Keys: Up and Down walk the left list; Right or Tab go into the right page, Left or Shift+Tab come back. Esc cancels a
## question, else goes from a section back to the root, else resumes. On the world map picture the arrow keys pan it (+ and -
## zoom); Shift+Tab or Esc leave it.
##
## It is opened by Hud (main_hud.gd) on Esc when the game is free. While open it pauses the tree (it and its layer keep
## running: process_mode ALWAYS) and holds HudEvents.screen_open. It never opens itself, and it hands the tree back on every
## way out. Loaded by path (no class_name). The whole menu is laid out in the frame's own pixels (FRAME) inside one stage that
## is scaled to fit the viewport and centred, so it keeps its shape at any window size.

signal opened
signal closed

const Kit = preload("res://scripts/ui/pause_menu_kit.gd")
const Pages = preload("res://scripts/ui/pause_menu_pages.gd")
const More = preload("res://scripts/ui/pause_menu_more.gd")

const FRAME_ART := "res://assets/ui/pause_frame.webp"
const LOGO_ART := "res://assets/ui/evervale_logo.webp"
const TITLE_SCENE := "res://scenes/StartScreen.tscn"
const WORLD_MAP_SCENE := "res://scenes/WorldMap.tscn"
const SETTINGS_PATH := "user://evervale_settings.cfg"

## The frame picture's size in pixels. Everything below is in these pixels.
const FRAME := Vector2(1498, 1050)
## Inside the dark page, and inside the parchment page (measured from the picture).
const LEFT_RECT := Rect2(125, 112, 490, 830)
const RIGHT_RECT := Rect2(712, 140, 664, 792)
const LOGO_RECT := Rect2(185, 118, 370, 150)
const SUBTITLE_RECT := Rect2(125, 270, 490, 44)
const CLOSE_RECT := Rect2(1396, 66, 66, 66)
const NAV_X := 142.0
const NAV_W := 456.0
const NAV_TOP := 334.0
const RESUME_H := 80.0
const NAV_H := 70.0
const NAV_GAP := 12.0
## A section's left page: its heading, the flourish under it, its sub-items, and Back at the foot (clear of the vines).
const HEADER_RECT := Rect2(125, 132, 490, 80)
const HEADER_DIVIDER_Y := 222.0
## The part of the heading clear of the vine (left) and the page's edge (right), in the heading's own pixels.
const HEADER_LEFT := 80.0
const HEADER_RIGHT := 480.0
const SUB_X := 150.0
const SUB_W := 440.0
const SUB_TOP := 262.0
const SUB_H := 70.0
const SUB_GAP := 14.0
const BACK_RECT := Rect2(400, 864, 190, 58)
## The right page: its title, and the lowest its content may reach (above the lighthouse and plant drawing, which begins at
## about y 672 in the frame, 532 in the page).
const TITLE_RECT := Rect2(0, 6, 664, 64)
const CONTENT_TOP := 80.0
const CONTENT_BOTTOM := 528.0

const NAV := [
	{"id": "resume", "label": "Resume", "icon": "resume", "chevron": false},
	{"id": "journal", "label": "Journal", "icon": "journal", "chevron": true},
	{"id": "inventory", "label": "Inventory", "icon": "inventory", "chevron": false},
	{"id": "map", "label": "Map", "icon": "map", "chevron": false},
	{"id": "game", "label": "Game Management", "icon": "game", "chevron": true},
	{"id": "settings", "label": "Settings", "icon": "settings", "chevron": true},
	{"id": "leave", "label": "Leave Game", "icon": "leave", "chevron": true},
]
## Each section's sub-items: [id, label, icon]. The inventory's are the game's own kinds of item (inventory_screen.gd
## CATEGORIES, the categories of data/items.json).
const SECTIONS := {
	"journal": {"label": "Journal", "icon": "journal", "subs": [["story", "Story", "story"], ["missions", "Missions", "missions"], ["discoveries", "Discoveries", "discoveries"], ["notes", "Notes", "notes"]]},
	"inventory": {"label": "Inventory", "icon": "inventory", "subs": [["all", "All Items", "all"], ["key", "Key Items", "key"], ["documents", "Documents", "documents"], ["clues", "Clues", "clues"], ["personal", "Personal", "personal"]]},
	"map": {"label": "Map", "icon": "map", "subs": [["world", "World Map", "world"], ["area", "Area Map", "area"]]},
	"game": {"label": "Game Management", "icon": "game", "subs": [["save", "Save Game", "save"], ["load", "Load Game", "load"]]},
	"settings": {"label": "Settings", "icon": "settings", "subs": [["audio", "Audio", "audio"], ["graphics", "Graphics", "graphics"], ["controls", "Controls", "controls"], ["gameplay", "Gameplay", "gameplay"]]},
	"leave": {"label": "Leave Game", "icon": "leave", "subs": [["menu", "Main Menu", "menu"], ["exit", "Exit Game", "exit"]]},
}
## The window sizes offered in windowed mode (those that fit the screen).
const WINDOW_SIZES := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]

## The screen on show: "root" or a section id. The sub-item chosen in it, and the question waiting for a yes ("load"), if any.
var screen := "root"
var tab := ""
var is_open := false
var confirming := ""
## What the menu does for the things that end the game or leave the scene. Tests swap them.
var quit_action: Callable
var scene_action: Callable
## How a loaded game opens: behind the loading screen.
var load_action: Callable
## The root's buttons, and the open section's sub-item buttons (by id) and Back.
var nav := {}
var subs := {}
var back_button: Button
var objective := {}
var places: Array = []
## The item chosen on the Inventory page, and the half of Missions on show ("active" or "completed").
var selected_item := ""
var mission_view := "active"
## The world map's zoom (1 = the whole map fits its frame) and the map pixel at the frame's centre; kept while the menu is open.
var map_zoom := 1.0
var map_center := Vector2(-1, -1)

var _stage: Control
var _root_group: Control
var _section_group: Control
var _right: Control
var _subtitle: Label
var _content_tween: Tween
var _fade_tween: Tween
var _status := ""
## The slot a question on the Game Management pages is about (0: the autosave).
var asked_slot := 0
var _objective_signalled := false
var _volume_labels := {}
## Where the settings are kept, and whether they are kept at all: only a run of the game on the real save keeps them. A test
## sets both (to a file of its own) and never needs to touch SaveSystem.save_path.
var settings_path := SETTINGS_PATH
## null: decided by the save in use (the real save keeps settings, the test save does not); true or false: set by a test.
var persist_settings = null


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	quit_action = func(): get_tree().quit()
	scene_action = func(path: String): get_tree().change_scene_to_file(path)
	load_action = func(path: String): get_tree().root.add_child(load("res://scripts/ui/loading_screen.gd").new(path))


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	get_viewport().size_changed.connect(_fit)
	_build()
	_fit()
	HudEvents.objective_changed.connect(_on_objective_changed)
	HudEvents.objective_cleared.connect(_on_objective_cleared)
	HudEvents.places_changed.connect(func(list: Array): places = list)
	_apply_saved_settings()


func _exit_tree() -> void:
	# Never leave the game paused or its input held because the menu went away while open.
	if is_open:
		is_open = false
		HudEvents.screen_open = false
		var tree := get_tree()
		if tree != null:
			tree.paused = false


## The viewport is covered, and the frame is fitted into it keeping its shape, centred.
func _fit() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	_layout(size)


## Scales and centres the stage for a viewport of this size.
func _layout(view: Vector2) -> void:
	if _stage == null:
		return
	var fit := minf(view.x / FRAME.x, view.y / FRAME.y)
	_stage.scale = Vector2(fit, fit)
	_stage.position = (view - FRAME * fit) / 2.0


func open() -> bool:
	if is_open or not is_inside_tree():
		return false
	is_open = true
	if not _objective_signalled:
		_seed_objective()
	_subtitle.text = UiData.chapter_title()
	confirming = ""
	_status = ""
	mission_view = "active"
	map_zoom = 1.0
	map_center = Vector2(-1, -1)
	visible = true
	_fit()
	HudEvents.screen_open = true
	get_tree().paused = true
	select_screen("root")
	if _fade_tween:
		_fade_tween.kill()
	modulate.a = 0.0
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", 1.0, 0.15)
	_focus_later.bind(nav["resume"]).call_deferred()
	opened.emit()
	return true


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	HudEvents.screen_open = false
	get_tree().paused = false
	closed.emit()


## Esc, or a right click: cancels a question first, then goes from a section back to the root, then resumes the game.
func go_back() -> void:
	HudEvents.menu_sound.emit("back")
	var asked_by := "%s_button_%d" % ["load" if confirming == "load" else "save", asked_slot]
	if confirming != "":
		confirming = ""
		_rebuild_right()
		# The question is gone: the keyboard goes back to the button that asked it.
		var origin := _right.find_child(asked_by, true, false)
		if origin != null:
			_focus_later.bind(origin).call_deferred()
	elif screen != "root":
		var came_from := screen
		select_screen("root")
		_focus_later.bind(nav[came_from]).call_deferred()
	else:
		close()


## A right click is Esc for the mouse. It is taken here, before the buttons and pages of the menu, so it works anywhere on it.
func _input(event: InputEvent) -> void:
	if is_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		go_back()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_back()


## Shows the root, or drills down into a section (its first sub-item chosen).
func select_screen(id: String) -> void:
	screen = id
	tab = SECTIONS[id].subs[0][0] if SECTIONS.has(id) else ""
	confirming = ""
	_status = ""
	_root_group.visible = id == "root"
	_build_section()
	_rebuild_right()


## Chooses a sub-item of the open section: it turns gold and the right page shows it.
func select_tab(id: String) -> void:
	tab = id
	confirming = ""
	_status = ""
	for sub_id in subs:
		Kit.set_selected(subs[sub_id], sub_id == id)
	_rebuild_right()


# --- Building ---------------------------------------------------------------------------------------------------------

func _build() -> void:
	# The game behind the book is blurred and darkened, so the book stands on its own (the HUD included).
	var dim := ColorRect.new()
	dim.name = "backdrop"
	dim.color = Color(0, 0, 0, 0.6)
	dim.material = Kit.backdrop_material()
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.fill(dim))

	_stage = Control.new()
	_stage.size = FRAME
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The frame is scaled down to fit, so it is filtered smoothly (the project's default is nearest).
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_stage)
	var frame := UiKit.picture(Kit.texture(FRAME_ART))
	Kit.place(frame, Rect2(Vector2.ZERO, FRAME))
	_stage.add_child(frame)

	# The root's left page. It is hidden, never freed, while a section is open, so its buttons stay valid.
	_root_group = Control.new()
	_root_group.name = "root_group"
	_root_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_group.size = FRAME
	_stage.add_child(_root_group)
	var logo := UiKit.picture(Kit.texture(LOGO_ART))
	Kit.place(logo, LOGO_RECT)
	_root_group.add_child(logo)
	_subtitle = UiKit.label(32, Kit.GOLD)
	_subtitle.add_theme_font_override("font", UiKit.italic_font())
	_subtitle.text = UiData.chapter_title()
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Kit.place(_subtitle, SUBTITLE_RECT)
	_root_group.add_child(_subtitle)
	var y := NAV_TOP
	for entry in NAV:
		var is_resume: bool = entry.id == "resume"
		var b := Kit.button(entry.label, "resume" if is_resume else "nav", 38 if is_resume else 30)
		b.name = "nav_" + str(entry.id)
		Kit.decorate(b, entry.icon, entry.chevron)
		var height := RESUME_H if is_resume else NAV_H
		Kit.place(b, Rect2(NAV_X, y, NAV_W, height))
		b.pressed.connect(_on_nav.bind(entry.id))
		_root_group.add_child(b)
		nav[entry.id] = b
		y += height + NAV_GAP

	# The open section's left page, built when a section is chosen.
	_section_group = Control.new()
	_section_group.name = "section_group"
	_section_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_section_group.size = FRAME
	_section_group.visible = false
	_stage.add_child(_section_group)

	_right = Control.new()
	_right.name = "right"
	_right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right.clip_contents = true
	Kit.place(_right, RIGHT_RECT)
	_stage.add_child(_right)

	var cross := CloseCross.new()
	cross.name = "close_cross"
	Kit.place(cross, CLOSE_RECT)
	cross.pressed.connect(close)
	_stage.add_child(cross)
	# The cross is for the mouse; the keyboard has Esc and Resume. It is kept out of the Tab order, so Tab never lands on it.
	for hit in cross.find_children("*", "BaseButton", true, false):
		(hit as Control).focus_mode = Control.FOCUS_NONE


func _on_nav(id: String) -> void:
	if id == "resume":
		close()
		return
	select_screen(id)
	_focus_later.bind(subs[tab]).call_deferred()


## The open section's left page: its icon and name, a flourish, its sub-items (the chosen one gold), the compass rose under
## the Map's, and Back at the foot. Built from nothing each time a section opens; empty and hidden at the root.
func _build_section() -> void:
	for child in _section_group.get_children():
		_section_group.remove_child(child)
		child.queue_free()
	subs.clear()
	back_button = null
	_section_group.visible = screen != "root"
	if screen == "root":
		return
	var section: Dictionary = SECTIONS[screen]
	var header := Control.new()
	header.name = "section_header"
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Kit.place(header, HEADER_RECT)
	_section_group.add_child(header)
	# The heading is centred, but kept clear of the vine at the page's left edge: a long name is set smaller to fit.
	var icon_side := 54.0
	var font_size := 46
	var text_w := UiKit.bold_font().get_string_size(section.label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while font_size > 32 and text_w + icon_side + 18.0 > HEADER_RIGHT - HEADER_LEFT:
		font_size -= 2
		text_w = UiKit.bold_font().get_string_size(section.label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var start := maxf(HEADER_LEFT, (HEADER_RECT.size.x - text_w - icon_side - 18.0) / 2.0)
	var label := UiKit.label(font_size, Kit.GOLD_LIT)
	label.name = "section_title"
	label.add_theme_font_override("font", UiKit.bold_font())
	label.text = section.label
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Kit.place(label, Rect2(start + icon_side + 18.0, 0, text_w + 8.0, HEADER_RECT.size.y))
	header.add_child(label)
	var icon_id: String = section.icon
	header.draw.connect(func(): Kit.draw_icon(header, icon_id, Vector2(start, HEADER_RECT.size.y / 2.0), icon_side, Kit.GOLD))
	var line := Kit.divider(380.0)
	line.position = Vector2(LEFT_RECT.position.x + (LEFT_RECT.size.x - 380.0) / 2.0, HEADER_DIVIDER_Y)
	_section_group.add_child(line)
	var y := SUB_TOP
	for def in section.subs:
		var b := Kit.button(def[1], "sub", 30)
		b.name = "sub_" + str(def[0])
		b.set_meta("text_margin", 84.0)
		Kit.decorate(b, def[2], false)
		Kit.set_selected(b, def[0] == tab)
		Kit.place(b, Rect2(SUB_X, y, SUB_W, SUB_H))
		b.pressed.connect(_on_sub.bind(str(def[0])))
		_section_group.add_child(b)
		subs[def[0]] = b
		y += SUB_H + SUB_GAP
	if screen == "map":
		var rose := Kit.compass(230.0)
		rose.position = Vector2(LEFT_RECT.position.x + (LEFT_RECT.size.x - 230.0) / 2.0, y + 60.0)
		_section_group.add_child(rose)
	back_button = Kit.button("Back", "back", 30)
	back_button.name = "back"
	back_button.set_meta("kind", "back")
	Kit.place(back_button, BACK_RECT)
	back_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var back_art := back_button
	back_button.draw.connect(func():
		var h := back_art.size.y
		var tw := UiKit.font().get_string_size("Back", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var x := (back_art.size.x - tw) / 2.0 - 26.0
		back_art.draw_polyline(PackedVector2Array([Vector2(x + 8, h * 0.5 - 10), Vector2(x, h * 0.5), Vector2(x + 8, h * 0.5 + 10)]), Kit.GOLD_EDGE, 3.5, true))
	back_button.pressed.connect(go_back)
	_section_group.add_child(back_button)


func _on_sub(id: String) -> void:
	if id != tab:
		select_tab(id)


## Chooses an item on the Inventory page (by a click, Enter, or the keyboard moving onto its slot): the slot turns gold and
## the detail beside the grid shows it. Only the detail is rebuilt, so the grid, its scroll and the keyboard stay as they are.
func select_item(id: String) -> void:
	if id == selected_item and screen == "inventory" and _right.find_child("item_detail", true, false) != null:
		return
	selected_item = id
	if screen == "inventory":
		Pages.show_item(self)
		_wire_focus()


## Shows the active missions or the completed ones.
func select_missions(view: String) -> void:
	mission_view = view
	_rebuild_right.call_deferred(true)


## Builds the page for the screen and sub-item on show. A quiet rebuild (a choice made on the same page) keeps the scroll and
## skips the slide.
func _rebuild_right(quiet := false) -> void:
	# Remember which control of the page has the keyboard, to hand it to the same one (by name) in the rebuilt page.
	var focus_name := ""
	var holder := get_viewport().gui_get_focus_owner()
	if holder != null and _right.is_ancestor_of(holder):
		focus_name = str(holder.name)
	var old_scroll: ScrollContainer = _right.find_child("scroll", true, false)
	var keep_scroll := old_scroll.scroll_vertical if quiet and old_scroll != null else 0
	for child in _right.get_children():
		_right.remove_child(child)
		child.queue_free()
	_volume_labels.clear()
	match screen:
		"root": Pages.root(self)
		"journal": Pages.journal(self)
		"inventory": Pages.inventory(self)
		"map": More.map(self)
		"game": More.game(self)
		"settings": More.settings(self)
		"leave": More.leave(self)
	_wire_focus()
	if focus_name != "":
		var again := _right.find_child(focus_name, true, false)
		if again != null and again is Control and (again as Control).focus_mode == Control.FOCUS_ALL:
			_focus_later.bind(again).call_deferred()
	if quiet:
		_restore_scroll.bind(keep_scroll).call_deferred()
		return
	# A short fade and slide when a page changes.
	if _content_tween:
		_content_tween.kill()
	_right.modulate.a = 0.0
	_right.position = RIGHT_RECT.position + Vector2(16, 0)
	_content_tween = create_tween().set_parallel(true)
	_content_tween.tween_property(_right, "modulate:a", 1.0, 0.15)
	_content_tween.tween_property(_right, "position", RIGHT_RECT.position, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _restore_scroll(value: int) -> void:
	var scroll: ScrollContainer = _right.find_child("scroll", true, false)
	if scroll != null:
		scroll.scroll_vertical = value


# --- Small builders used by the pages ------------------------------------------------------------------------------------

## The page's title, centred between two flourishes.
func _title(text: String) -> Control:
	var size_px := 42
	while size_px > 32 and UiKit.bold_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > TITLE_RECT.size.x - 140.0:
		size_px -= 2
	var title := Kit.flourish_title(text, size_px, TITLE_RECT.size.x, TITLE_RECT.size.y)
	title.position = TITLE_RECT.position
	_right.add_child(title)
	return title


## A scrolling column in an area of the right page. Returns the column to add rows to.
func _scrolling(area: Rect2, scroll_name := "scroll") -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = scroll_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	Kit.place(scroll, area)
	_right.add_child(scroll)
	var column := VBoxContainer.new()
	column.name = "column"
	column.add_theme_constant_override("separation", 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	Kit.style_scroll(scroll)
	_fade_edges(scroll, area)
	return column


## Soft parchment fades over the top and bottom edges of a scrolling area, each shown only while there is more to scroll
## that way, so a line cut by the edge melts into the page instead of showing half its height.
func _fade_edges(scroll: ScrollContainer, area: Rect2, parent: Control = null) -> void:
	var holder: Control = parent if parent != null else _right
	var fades := []
	for top in [true, false]:
		var fade := TextureRect.new()
		fade.name = "fade_top" if top else "fade_bottom"
		fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fade.texture = Kit.fade_texture(_parchment_at(area, top), top)
		fade.stretch_mode = TextureRect.STRETCH_SCALE
		fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var h := 34.0
		Kit.place(fade, Rect2(area.position.x, area.position.y if top else area.end.y - h, area.size.x - 14.0, h))
		fade.visible = false
		holder.add_child(fade)
		fades.append(fade)
	var bar := scroll.get_v_scroll_bar()
	var update := func():
		if not is_instance_valid(bar) or not is_instance_valid(fades[0]):
			return
		var more := bar.max_value - bar.page > 1.0
		fades[0].visible = more and bar.value > 1.0
		fades[1].visible = more and bar.value < bar.max_value - bar.page - 1.0
	bar.value_changed.connect(func(_v): update.call())
	bar.changed.connect(update)


## The colour of the parchment just inside the top or bottom edge of an area of the right page (read from the frame).
func _parchment_at(area: Rect2, top: bool) -> Color:
	var frame := Kit.texture(FRAME_ART)
	var image := frame.get_image() if frame != null else null
	if image == null or image.is_empty():
		return Color("#ecd8ad")
	if image.is_compressed():
		image.decompress()
	var y := RIGHT_RECT.position.y + (area.position.y + 6.0 if top else area.end.y - 6.0)
	var total := Color(0, 0, 0, 0)
	var n := 0
	for i in 9:
		var x := RIGHT_RECT.position.x + area.position.x + area.size.x * (0.1 + 0.1 * i)
		total += image.get_pixel(clampi(int(x), 0, image.get_width() - 1), clampi(int(y), 0, image.get_height() - 1))
		n += 1
	return Color(total.r / n, total.g / n, total.b / n, 1.0)


func _words(parent: Control, text: String, font_size: int, colour: Color, bold := false) -> Label:
	var label := UiKit.label(font_size, colour)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	if bold:
		label.add_theme_font_override("font", UiKit.bold_font())
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label


## The line a page shows when there is nothing to list.
func _empty(parent: Control, text: String) -> Label:
	var label := _words(parent, text, 28, Kit.INK_SOFT)
	label.add_theme_font_override("font", UiKit.italic_font())
	label.name = "empty"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(0, 90)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _checkbox(ticked: bool) -> Control:
	return Kit.checkbox(ticked)


## A listed thing: an optional checkbox, a title, and its words under it.
func _entry(parent: Control, title: String, body: String, ticked := false, with_box := false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	if with_box:
		row.add_child(_checkbox(ticked))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	_words(text, title, 30, Kit.INK, true)
	if body != "":
		_words(text, body, 26, Kit.INK_SOFT)
	return row


## A button on the parchment: "gold" for the one that does the thing, "dark" for the rest.
func _action(parent: Control, text: String, callback: Callable, disabled := false, kind := "gold") -> Button:
	var b := Kit.button(text, kind, 30)
	b.custom_minimum_size = Vector2(260, 62)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = disabled
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


# --- Actions ----------------------------------------------------------------------------------------------------------

func _ask(question: String, slot := 0) -> void:
	confirming = question
	asked_slot = slot
	_rebuild_right()
	var cancel := _right.find_child("cancel_button", true, false)
	if cancel != null:
		_focus_later.bind(cancel).call_deferred()


## Gives a control the keyboard focus on the next idle, if it is still in the tree and shown by then.
func _focus_later(control: Control) -> void:
	if is_instance_valid(control) and control.is_inside_tree() and control.is_visible_in_tree():
		control.grab_focus()


## The yes: does what was asked. Nothing that leaves the game happens without it.
func _confirmed() -> void:
	var asked := confirming if confirming != "" else tab
	confirming = ""
	match asked:
		"load":
			if SaveSystem.load_slot(asked_slot):
				HudEvents.inventory_changed.emit()
				close()
				load_action.call(SaveSystem.resume_scene())
			else:
				_status = "There is no save to load."
				_rebuild_right()
		"replace":
			_write_slot(asked_slot)
		"menu":
			SaveSystem.save_game()
			close()
			scene_action.call(TITLE_SCENE)
		"exit":
			quit_action.call()


## Save on a slot: an empty one is saved into at once, one that holds a game asks first.
func _save_game(slot: int) -> void:
	if SaveSystem.read_slot(slot).is_empty():
		_write_slot(slot)
	else:
		_ask("replace", slot)


func _write_slot(slot: int) -> void:
	if SaveSystem.save_slot(slot):
		HudEvents.menu_sound.emit("save")
		_status = "Saved in slot %d at %s." % [slot, More.Facts.date_and_time(More.Facts.saved_at(slot))[1]]
	else:
		_status = "The game could not be saved."
	_rebuild_right()
	var again := _right.find_child("save_button_%d" % slot, true, false)
	if again != null:
		_focus_later.bind(again).call_deferred()


func _open_world_map() -> void:
	close()
	scene_action.call(WORLD_MAP_SCENE)


## Read or View on an item: the menu closes (the game is unpaused), then the HUD's viewer shows it, as from the inventory.
func _read_item(item_id: String) -> void:
	close()
	HudEvents.item_view_requested.emit(item_id)


## Open on a box: the menu closes, then the HUD opens the box, as from the inventory.
func _open_item(item_id: String) -> void:
	close()
	HudEvents.item_open_requested.emit(item_id)


## View on a photograph in the Journal: the menu closes, then the HUD's photo viewer opens on it.
func _view_photo(photo_id: String) -> void:
	close()
	HudEvents.photo_view_requested.emit(photo_id)


# --- Settings ---------------------------------------------------------------------------------------------------------

## The volume of an audio bus, 0 to 1 (0 when muted).
func _bus_volume(bus: int) -> float:
	return db_to_linear(AudioServer.get_bus_volume_db(bus)) if not AudioServer.is_bus_mute(bus) else 0.0


func _saved_volume() -> float:
	return _bus_volume(0)


func _saved_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _saved_vsync() -> bool:
	return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED


## The window sizes that fit the screen the window is on.
func _window_presets() -> Array:
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()).size
	var out: Array = []
	for preset in WINDOW_SIZES:
		if usable == Vector2i.ZERO or (preset.x <= usable.x and preset.y <= usable.y):
			out.append(preset)
	return out


func _on_volume_changed(value: float, bus: int) -> void:
	_set_bus_volume(bus, value / 100.0)
	if _volume_labels.has(bus) and is_instance_valid(_volume_labels[bus]):
		(_volume_labels[bus] as Label).text = "%d%%" % int(value)
	_save_settings()


func _set_bus_volume(bus: int, linear: float) -> void:
	AudioServer.set_bus_mute(bus, linear <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(linear, 0.001)))


func _set_volume(linear: float) -> void:
	_set_bus_volume(0, linear)


func _on_fullscreen_toggled(on: bool) -> void:
	_set_fullscreen(on)
	_save_settings()
	# The window sizes are offered only in a window.
	_rebuild_right.call_deferred(true)


func _set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


## A walk speed pill was chosen: it is applied at once (HudEvents.walk_multiplier is what the game reads), kept, and the
## pills show which one is chosen.
func _on_walk_speed(id: String, pills: Dictionary) -> void:
	HudEvents.set_walk_speed(id)
	for key in pills:
		if is_instance_valid(pills[key]):
			Kit.set_selected(pills[key], key == HudEvents.walk_speed)
	_save_settings()


func _on_vsync_toggled(on: bool) -> void:
	_set_vsync(on)
	_save_settings()


func _set_vsync(on: bool) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)


func _on_window_size(preset: Vector2i) -> void:
	_set_window_size(preset)
	_save_settings()
	_rebuild_right.call_deferred(true)


## Sizes the window (in windowed mode only) and centres it on its screen.
func _set_window_size(preset: Vector2i) -> void:
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	DisplayServer.window_set_size(preset)
	var screen_rect := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	if screen_rect.size != Vector2i.ZERO:
		DisplayServer.window_set_position(screen_rect.position + (screen_rect.size - preset) / 2)


## A run of the game (not a test) keeps the settings in a file, and applies them when the game starts.
func _persisting() -> bool:
	if persist_settings != null:
		return bool(persist_settings)
	return SaveSystem.save_path == SaveSystem.SAVE_PATH


func _save_settings() -> void:
	if not _persisting():
		return
	var config := ConfigFile.new()
	config.set_value("audio", "master", _saved_volume())
	for bus in range(1, AudioServer.bus_count):
		config.set_value("audio", AudioServer.get_bus_name(bus), _bus_volume(bus))
	config.set_value("graphics", "fullscreen", _saved_fullscreen())
	config.set_value("graphics", "vsync", _saved_vsync())
	config.set_value("gameplay", "walk_speed", HudEvents.walk_speed)
	if not _saved_fullscreen():
		config.set_value("graphics", "window_size", DisplayServer.window_get_size())
	else:
		# Fullscreen keeps the window size chosen before.
		var before := ConfigFile.new()
		if before.load(settings_path) == OK and before.has_section_key("graphics", "window_size"):
			config.set_value("graphics", "window_size", before.get_value("graphics", "window_size"))
	config.save(settings_path)


func _apply_saved_settings() -> void:
	if not _persisting():
		return
	var config := ConfigFile.new()
	if config.load(settings_path) != OK:
		return
	_set_volume(float(config.get_value("audio", "master", 1.0)))
	for bus in range(1, AudioServer.bus_count):
		if config.has_section_key("audio", AudioServer.get_bus_name(bus)):
			_set_bus_volume(bus, float(config.get_value("audio", AudioServer.get_bus_name(bus), 1.0)))
	HudEvents.set_walk_speed(str(config.get_value("gameplay", "walk_speed", "normal")))
	if config.has_section_key("graphics", "vsync"):
		_set_vsync(bool(config.get_value("graphics", "vsync", true)))
	var saved_size = config.get_value("graphics", "window_size", null)
	if saved_size is Vector2i and _window_presets().has(saved_size):
		_set_window_size(saved_size)
	if bool(config.get_value("graphics", "fullscreen", false)):
		_set_fullscreen(true)


# --- The objective ----------------------------------------------------------------------------------------------------

func _on_objective_changed(title: String, description: String, complete: bool) -> void:
	_objective_signalled = true
	objective = {"title": title, "description": description, "complete": complete}


func _on_objective_cleared() -> void:
	_objective_signalled = true
	objective = {}


## Before the HUD has said anything, the objective is the one the missions give now.
func _seed_objective() -> void:
	var step := MissionTracker.current_step()
	if str(step.get("title", "")) == "":
		objective = {}
	else:
		objective = {"title": step.title, "description": MissionTracker._fill(str(step.get("description", ""))), "complete": false}


# --- Keyboard ---------------------------------------------------------------------------------------------------------

## The buttons of the left page on show, top to bottom.
func _left_buttons() -> Array:
	if screen == "root":
		return nav.values()
	var out: Array = subs.values()
	if back_button != null:
		out.append(back_button)
	return out


## The left button the right page comes back to: Resume at the root, the chosen sub-item in a section.
func _left_anchor() -> Control:
	return nav["resume"] if screen == "root" else subs.get(tab, back_button)


## Up and Down walk the left list; Tab and Right go to the right page, Shift+Tab and Left come back. Tab walks the right
## page's controls in order and, after the last, comes back to the left page's anchor (Resume, or the chosen sub-item);
## Shift+Tab walks the same loop backwards. Nothing outside the book (the close cross) is in the loop.
func _wire_focus() -> void:
	var left := _left_buttons()
	var right := _right_controls()
	var anchor := _left_anchor()
	for i in left.size():
		var b: Button = left[i]
		b.focus_neighbor_top = b.get_path_to(left[i - 1]) if i > 0 else b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(left[i + 1]) if i < left.size() - 1 else b.get_path_to(b)
		b.focus_neighbor_left = b.get_path_to(b)
		if right.is_empty():
			b.focus_neighbor_right = b.get_path_to(b)
			b.focus_next = b.get_path_to(left[(i + 1) % left.size()])
			b.focus_previous = b.get_path_to(left[(i - 1 + left.size()) % left.size()])
		else:
			b.focus_neighbor_right = b.get_path_to(right[0])
			b.focus_next = b.get_path_to(right[0])
			b.focus_previous = b.get_path_to(right[-1])
	if right.is_empty() or anchor == null:
		return
	for i in right.size():
		var control: Control = right[i]
		control.focus_next = control.get_path_to(right[i + 1] if i < right.size() - 1 else anchor)
		control.focus_previous = control.get_path_to(right[i - 1] if i > 0 else anchor)
		if control.has_meta("own_arrows"):
			continue
		# Only the controls in the page's left column lead back across; a grid's other columns step within the grid.
		if int(control.get_meta("column", 0)) == 0:
			control.focus_neighbor_left = control.get_path_to(anchor)
	if screen == "inventory":
		Pages.wire_inventory(self)


## The right page's controls the keyboard can reach, in the order they are on the page.
func _right_controls() -> Array:
	var out: Array = []
	for node in _right.find_children("*", "Control", true, false):
		var control := node as Control
		if control.focus_mode != Control.FOCUS_ALL or (control is BaseButton and (control as BaseButton).disabled):
			continue
		if _shown_in_right(control):
			out.append(control)
	return out


## Whether a control of the right page is shown (it and every holder up to the page are visible).
func _shown_in_right(control: Control) -> bool:
	var node: Node = control
	while node != null and node != _right:
		if node is CanvasItem and not (node as CanvasItem).visible:
			return false
		node = node.get_parent()
	return node == _right


func _first_right_control() -> Control:
	var right := _right_controls()
	return right[0] if not right.is_empty() else null
