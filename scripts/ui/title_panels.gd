extends RefCounted
## The pages the title screen (start_screen.gd) opens from its menu, in the look of docs/title_menus_reference.webp (the dark
## panel and gold line, see title_style.gd): Load Game (the autosave and the four save slots as cards), Settings (a hub of four pages: Gameplay,
## Audio, Display, Controls, with the same real options as the pause menu's Settings), Gallery (the pictures the player has
## found, and the cutscenes seen, as a grid of thumbnails that open larger) and Credits (read from data/credits.json). Each
## builder fills a container with controls, sized for the 960x540 screen. Settings go through the pause menu's own functions
## (the HUD owns one), so both menus change and keep the same settings. Loaded by preload path (no class_name).

const Kit = preload("res://scripts/ui/pause_menu_kit.gd")
const Facts = preload("res://scripts/ui/pause_menu_facts.gd")
const More = preload("res://scripts/ui/pause_menu_more.gd")
const Style = preload("res://scripts/ui/title_style.gd")
const Stepper = preload("res://scripts/ui/title_stepper.gd")

const CREDITS_FILE := "res://data/credits.json"
const INK := Style.CREAM
const INK_SOFT := Style.CREAM_SOFT
const HEADING := Style.GOLD
## The settings pages, in order: [id, label, glyph, what the hub says about it]. Only pages with real options are here.
const SETTINGS_TABS := [
	["gameplay", "Gameplay", "gamepad", "Adjust how fast you walk, and see how to play."],
	["audio", "Audio", "speaker", "Adjust the volume of Evervale's sound."],
	["graphics", "Display", "monitor", "Choose the window size, windowed or fullscreen, and vertical sync."],
	["controls", "Controls", "keyboard", "See the keys and mouse actions the game uses."],
]
## The gallery's pages: [id, label, glyph].
const GALLERY_TABS := [["illustrations", "Illustrations", "picture"], ["cutscenes", "Cutscenes", "film"]]
const PER_PAGE := 9
## The scene each cutscene happens in, for the picture of its gallery card (the cutscene registry has no pictures of its own).
const CUTSCENE_SCENES := {"CS-001": "exterior_home", "CS-002": "home_floor1", "CS-003": "home_floor1"}
const THUMB := Vector2(100, 58)


# --- Small pieces ---------------------------------------------------------------------------------------------------------

static func words(parent: Control, text: String, size: int, colour: Color = INK, _bold := false) -> Label:
	return Style.words(parent, text, size, colour)


static func centred(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## A gold heading with a thin line under it.
static func section(parent: Control, text: String) -> void:
	var head := words(parent, text, 24, HEADING, true)
	head.name = "section_" + text.to_lower().replace(" ", "_")
	Style.rule(parent)


static func note(parent: Control, text: String) -> Label:
	var label := words(parent, text, 18, INK_SOFT)
	label.name = "note"
	return label


static func button(text: String, kind := "secondary", glyph_id := "", size := 20) -> Button:
	return Style.button(text, kind, glyph_id, size)


static func _clear(body: Control) -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()


static func _column(body: Control, separation := 4) -> VBoxContainer:
	_clear(body)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", separation)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(column)
	return column


## A picture in a thin gold-brown frame, cropped to fill `side`.
static func framed(texture: Texture2D, side: Vector2) -> PanelContainer:
	var frame := PanelContainer.new()
	var style := Style.box(Style.PANEL_DEEP, Style.GOLD_DIM, 2, 6)
	style.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", style)
	frame.clip_contents = true
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var art := UiKit.picture(texture)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	art.custom_minimum_size = side
	frame.add_child(art)
	return frame


# --- Load Game ------------------------------------------------------------------------------------------------------------

## The autosave and the four save slots, each a card in one row (a picture of where it was saved, its name and day, the chapter and place,
## the date and time) with a Load button at its end; an empty one says so and its button is off. `on_load` is called with the slot's
## number (0: the autosave). Returns the first button that can be pressed, null when there is nothing to load.
static func load_page(body: Control, on_load: Callable) -> Button:
	var column := _column(body, 6)
	var first: Button = null
	for slot in SaveSystem.SLOTS + 1:
		var saved := Facts.saved_state(slot)
		var card := PanelContainer.new()
		card.name = "save_card_%d" % slot
		var style := Style.box(Style.PANEL_DEEP, Style.GOLD_DIM, 2, 8)
		style.set_content_margin_all(6)
		style.content_margin_right = 12
		card.add_theme_stylebox_override("panel", style)
		column.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)
		var load := button("LOAD", "primary", "", 18)
		load.name = "load_button_%d" % slot
		load.custom_minimum_size = Vector2(104, 36)
		load.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		if saved.is_empty():
			var blank := ColorRect.new()
			blank.color = Color(Style.TILE_FILL)
			blank.custom_minimum_size = THUMB
			var holder := PanelContainer.new()
			holder.add_theme_stylebox_override("panel", Style.box(Style.PANEL_DEEP, Style.GOLD_DIM, 2, 6))
			holder.add_child(blank)
			row.add_child(holder)
			row.add_child(text)
			words(text, Facts.slot_name(slot), 22, INK, true).name = "slot_title"
			words(text, "Empty", 18, INK_SOFT).name = "slot_empty"
			load.disabled = true
		else:
			var info := Facts.summary(saved)
			var picture := Facts.picture_of_place(str(saved.get("current_location", "home")))
			var thumb := framed(Kit.crop(picture[0], picture[1], 400), THUMB)
			thumb.get_child(0).name = "slot_picture"
			row.add_child(thumb)
			row.add_child(text)
			words(text, "%s   ·   Day %d" % [Facts.slot_name(slot), info.day], 22, INK, true).name = "slot_title"
			words(text, "%s   ·   %s" % [info.chapter, info.place], 18, INK).name = "slot_place"
			var when := Facts.date_and_time(Facts.saved_at(slot))
			words(text, "%s   %s" % [when[0], when[1]], 18, INK_SOFT).name = "slot_time"
			load.pressed.connect(on_load.bind(slot))
			if first == null:
				first = load
		row.add_child(load)
	return first


# --- Settings -------------------------------------------------------------------------------------------------------------

## The HUD's pause menu, which holds the settings functions and keeps the settings file; null if there is none.
static func settings_host() -> Object:
	var tree := Engine.get_main_loop() as SceneTree
	var hud := tree.root.get_node_or_null("Hud") if tree != null else null
	return hud.get("pause_menu") if hud != null else null


static func tab_info(tab: String) -> Array:
	for entry in SETTINGS_TABS:
		if entry[0] == tab:
			return entry
	return []


## The hub: a large glyph, the page's name and what it adjusts (what is on the right of the tabs before a page is opened).
static func hub_page(body: Control, tab: String) -> void:
	var column := _column(body, 8)
	var info := tab_info(tab)
	if info.is_empty():
		return
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var icon := Control.new()
	icon.name = "hub_icon"
	icon.custom_minimum_size = Vector2(0, 72)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glyph_id: String = info[2]
	if glyph_id == "gamepad":
		glyph_id = "gamepad_line"
	icon.draw.connect(func(): Style.glyph(icon, glyph_id, icon.size / 2.0, 56.0, Style.GOLD, 3.0))
	column.add_child(icon)
	centred(words(column, str(info[1]), 34, INK)).name = "hub_name"
	var blurb := centred(words(column, str(info[3]), 20, INK_SOFT))
	blurb.name = "hub_text"
	blurb.custom_minimum_size.x = 180


## One settings page, built into `body`.
static func settings_page(body: Control, tab: String, rebuild: Callable) -> void:
	var column := _column(body, 2)
	var host := settings_host()
	match tab:
		"audio": _audio(column, host)
		"graphics": _graphics(column, host, rebuild)
		"controls": _controls(column)
		"gameplay": _gameplay(column, host)


## Whether a page has settings to reset and apply (Controls only lists keys).
static func page_has_settings(tab: String) -> bool:
	return tab in ["gameplay", "audio", "graphics"]


## Apply: the settings take effect as they are changed, and each change is already kept; this keeps them once more.
static func apply_settings() -> void:
	var host := settings_host()
	if host != null:
		host._save_settings()


## Reset: puts the page's settings back to their defaults (the ones the game starts with) and keeps them. Window size is left as
## it is, so Reset never resizes the window under the player.
static func reset_page(tab: String) -> void:
	var host := settings_host()
	match tab:
		"audio":
			for bus in AudioServer.bus_count:
				if host != null:
					host._set_bus_volume(bus, 1.0)
				else:
					AudioServer.set_bus_mute(bus, false)
					AudioServer.set_bus_volume_db(bus, 0.0)
		"gameplay":
			HudEvents.set_walk_speed("normal")
		"graphics":
			if host != null:
				host._set_fullscreen(false)
				host._set_vsync(true)
			else:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	if host != null:
		host._save_settings()


static func _audio(column: VBoxContainer, host: Object) -> void:
	for bus in AudioServer.bus_count:
		var line := Style.row(column, "%s Volume" % AudioServer.get_bus_name(bus), "bus_%d" % bus)
		var current := db_to_linear(AudioServer.get_bus_volume_db(bus)) if not AudioServer.is_bus_mute(bus) else 0.0
		var slider := HSlider.new()
		slider.name = "volume_slider" if bus == 0 else "volume_slider_%d" % bus
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = round(current * 100.0)
		slider.custom_minimum_size = Vector2(60, 30)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Style.style_slider(slider)
		line.add_child(slider)
		var percent := words(line, "%d%%" % int(slider.value), 22, INK)
		percent.name = "volume_label" if bus == 0 else "volume_label_%d" % bus
		percent.custom_minimum_size = Vector2(54, 0)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		percent.autowrap_mode = TextServer.AUTOWRAP_OFF
		slider.value_changed.connect(func(value: float):
			percent.text = "%d%%" % int(value)
			if host != null:
				host._on_volume_changed(value, bus)
			else:
				AudioServer.set_bus_mute(bus, value <= 0.1)
				AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value / 100.0, 0.001))))
	if AudioServer.bus_count == 1:
		note(column, "One volume for all of Evervale's sound, the title music included.")


static func _graphics(column: VBoxContainer, host: Object, rebuild: Callable) -> void:
	var fullscreen_now := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var vsync_now := DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	# Resolution: the window sizes that fit the screen (off while fullscreen).
	var presets: Array = host._window_presets() if host != null else [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
	var now := DisplayServer.window_get_size()
	var names: Array = []
	for preset in presets:
		names.append("%d × %d" % [preset.x, preset.y])
	var sizes = Stepper.new().setup(names, presets.find(now), "%d × %d" % [now.x, now.y])
	sizes.name = "window_sizes"
	sizes.set_enabled(not fullscreen_now)
	sizes.changed.connect(func(i: int):
		var preset: Vector2i = presets[i]
		if host != null:
			host._set_window_size(preset)
			host._save_settings()
		else:
			DisplayServer.window_set_size(preset)
		rebuild.call_deferred())
	Style.row(column, "Resolution", "row_resolution").add_child(sizes)
	# Display mode.
	var mode = Stepper.new().setup(["Windowed", "Fullscreen"], 1 if fullscreen_now else 0)
	mode.name = "fullscreen"
	mode.changed.connect(func(i: int):
		var on := i == 1
		if host != null:
			host._set_fullscreen(on)
			host._save_settings()
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
		rebuild.call_deferred())
	Style.row(column, "Display Mode", "row_mode").add_child(mode)
	# Vertical sync.
	var line := Style.row(column, "VSync", "row_vsync")
	var state := words(line, "On" if vsync_now else "Off", 22, INK)
	state.name = "vsync_state"
	state.autowrap_mode = TextServer.AUTOWRAP_OFF
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var vsync := Style.switch("vsync", vsync_now)
	vsync.toggled.connect(func(on: bool):
		state.text = "On" if on else "Off"
		if host != null:
			host._set_vsync(on)
			host._save_settings()
		else:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED))
	line.add_child(vsync)
	note(column, "The picture keeps its shape at any size." if not fullscreen_now else "Window sizes apply in a window: choose Windowed to pick one.")


static func _controls(column: VBoxContainer) -> void:
	for group in More.CONTROL_GROUPS:
		section(column, group[0])
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 4)
		column.add_child(grid)
		for pair in group[1]:
			var keys := HBoxContainer.new()
			keys.add_theme_constant_override("separation", 4)
			keys.custom_minimum_size = Vector2(130, 0)
			grid.add_child(keys)
			for key in pair[0]:
				keys.add_child(_key_chip(str(key)))
			var label := words(grid, pair[1], 20, INK)
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.custom_minimum_size.x = 60


static func _key_chip(text: String) -> Control:
	var chip := PanelContainer.new()
	var style := Style.box(UiKit.KEYCAP_FILL, UiKit.KEYCAP_EDGE, 2, 4)
	style.content_margin_left = 7
	style.content_margin_right = 7
	style.content_margin_top = 0
	style.content_margin_bottom = 0
	chip.add_theme_stylebox_override("panel", style)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := words(chip, text, 18, UiKit.KEYCAP_INK, true)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	return chip


static func _gameplay(column: VBoxContainer, host: Object) -> void:
	var line := Style.row(column, "Walk Speed", "row_walk")
	var names: Array = []
	var current := 0
	for i in HudEvents.WALK_SPEEDS.size():
		names.append(HudEvents.WALK_SPEEDS[i][1])
		if HudEvents.WALK_SPEEDS[i][0] == HudEvents.walk_speed:
			current = i
	var stepper = Stepper.new().setup(names, current)
	stepper.name = "walk_speeds"
	stepper.changed.connect(func(i: int):
		HudEvents.set_walk_speed(HudEvents.WALK_SPEEDS[i][0])
		if host != null:
			host._save_settings())
	line.add_child(stepper)
	note(column, "Fast is 1.6 times, Sonic 2.8 times Normal.")
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	column.add_child(gap)
	section(column, "How to play")
	for tip in More.TIPS:
		words(column, "·  " + tip, 19, INK)


# --- Gallery --------------------------------------------------------------------------------------------------------------

## What the player has found that is a picture: the photographs and clues discovered (data/evidence.json, data/clues.json) and
## the cutscenes seen. Each: {id, kind, title, image (texture), lines}; kind "scene" is a cutscene, the rest are illustrations.
## Only found things are ever listed: nothing locked is counted or named.
static func gallery_items(state: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	var evidence_state: Dictionary = state.get("evidence", {})
	for id in evidence_state:
		var record: Dictionary = GameData.evidence.get(id, {})
		var path := str(record.get("front", ""))
		if record.is_empty() or path == "":
			continue
		seen[id] = true
		out.append({"id": id, "kind": str(record.get("kind", "clue")), "title": str(record.get("title", id)),
			"image": Kit.texture(path), "lines": record.get("facts", [])})
	for id in state.get("collected_clues", []):
		if seen.has(id) or not GameData.clues.has(id):
			continue
		var clue: Dictionary = GameData.clues[id]
		var path := str(clue.get("image", ""))
		if path == "":
			continue
		seen[id] = true
		out.append({"id": id, "kind": "clue", "title": str(clue.get("title", id)), "image": Kit.texture(path),
			"lines": [str(clue.get("description_found", ""))]})
	for id in state.get("cutscenes_viewed", []):
		var scene_id: String = CUTSCENE_SCENES.get(id, "")
		if not GameData.cutscenes.has(id) or not Facts.SCENE_PICTURES.has(scene_id):
			continue
		var picture: Array = Facts.SCENE_PICTURES[scene_id]
		out.append({"id": id, "kind": "scene", "title": str(GameData.cutscenes[id].get("title", id)),
			"image": Kit.crop(picture[0], picture[1], 480), "lines": []})
	return out


## The items of one gallery page: "illustrations" (photographs and clues) or "cutscenes".
static func gallery_tab_items(items: Array, tab: String) -> Array:
	return items.filter(func(item): return (str(item.kind) == "scene") == (tab == "cutscenes"))


static func gallery_pages(count: int) -> int:
	return maxi(1, ceili(count / float(PER_PAGE)))


## The grid of thumbnails (or the invitation when there are none). `items` are one page's (at most nine); the rest of the
## nine cells are dim empty frames. `on_open` is called with an item to view it larger.
static func gallery_page(body: Control, items: Array, on_open: Callable, tab := "illustrations") -> Button:
	var column := _column(body, 10)
	if items.is_empty():
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 40)
		column.add_child(gap)
		centred(words(column, "Nothing here yet", 30, INK)).name = "gallery_empty_title"
		var invite := "Photographs, clues and moments you come across on your adventure will be kept here for you to look at again."
		if tab == "cutscenes":
			invite = "The moments of the story you have seen will be kept here for you to watch again."
		centred(words(column, invite, 20, INK_SOFT)).name = "gallery_empty"
		return null
	var grid := GridContainer.new()
	grid.name = "gallery_grid"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(grid)
	var first: Button = null
	for item in items:
		var tile := Button.new()
		tile.name = "tile_" + str(item.id)
		tile.custom_minimum_size = Vector2(60, 70)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.tooltip_text = str(item.title)
		tile.focus_mode = Control.FOCUS_ALL
		tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var normal := Style.box(Style.TILE_FILL, Style.GOLD_DIM, 2, 6)
		var lit := Style.box(Style.TILE_FILL, Style.GOLD_BRIGHT, 3, 6)
		lit.shadow_color = Color(Style.AMBER, 0.45)
		lit.shadow_size = 7
		for state in ["normal", "pressed"]:
			tile.add_theme_stylebox_override(state, normal)
		for state in ["hover", "focus"]:
			tile.add_theme_stylebox_override(state, lit)
		tile.pressed.connect(on_open.bind(item))
		var art := UiKit.picture(item.image)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.clip_contents = true
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
		tile.add_child(art)
		grid.add_child(tile)
		if first == null:
			first = tile
	for i in range(items.size(), PER_PAGE):
		var empty := PanelContainer.new()
		empty.name = "empty_%d" % i
		empty.custom_minimum_size = Vector2(60, 70)
		empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.add_theme_stylebox_override("panel", Style.box(Style.TILE_FILL, Color(Style.GOLD_DIM, 0.55), 2, 6))
		var lock := Control.new()
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.draw.connect(func(): Style.glyph(lock, "lock", lock.size / 2.0, 30.0, Color(Style.GOLD_DIM, 0.8), 2.0))
		empty.add_child(lock)
		grid.add_child(empty)
	return first


## One picture larger, with its title and what is known about it.
static func viewer_page(body: Control, item: Dictionary) -> void:
	var column := _column(body, 8)
	var row := HBoxContainer.new()
	row.name = "viewer"
	row.add_theme_constant_override("separation", 16)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	var frame := framed(item.image, Vector2(190, 140))
	frame.get_child(0).name = "viewer_picture"
	row.add_child(frame)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 6)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	words(text, str(item.title), 28, INK, true).name = "viewer_title"
	for line in item.lines:
		if str(line) != "":
			var label := words(text, str(line), 19, INK_SOFT)
			label.custom_minimum_size.x = 60


# --- Credits --------------------------------------------------------------------------------------------------------------

static func credits_data() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CREDITS_FILE))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {"title": "Evervale", "sections": []}


static func credits_page(body: Control) -> void:
	var data := credits_data()
	var column := _column(body, 4)
	column.name = "credits"
	centred(words(column, str(data.get("title", "Evervale")).to_upper(), 40, INK, true)).name = "credits_title"
	for entry in data.get("sections", []):
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 8)
		column.add_child(gap)
		centred(words(column, str(entry.get("heading", "")), 24, HEADING, true))
		for line in entry.get("lines", []):
			centred(words(column, str(line), 20, INK))
