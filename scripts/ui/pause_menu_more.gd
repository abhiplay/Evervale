extends RefCounted
## The right page of the pause menu (pause_menu.gd) for the Map (the world map picture to zoom and pan, the area map of the
## building the player is in), Game Management (the four save slots: Save Game; the autosave and the slots: Load Game), Settings (Audio, Graphics, Controls,
## Gameplay) and Leave Game (Main Menu, Exit Game, each a question card). The menu passes itself as `m`. Only what the game
## really holds is shown: what is in the save slots, the audio buses that exist, the places the player has found. Loaded by
## preload path (no class_name).

const Kit = preload("res://scripts/ui/pause_menu_kit.gd")
const Facts = preload("res://scripts/ui/pause_menu_facts.gd")
const Pages = preload("res://scripts/ui/pause_menu_pages.gd")

const MAP_ART := "res://assets/map/town_map.webp"
## The world map's frame on the page (its height follows the map's shape, so at the least zoom the whole town shows), the
## picture's window inside its gold border, the bar under it, and how far it zooms in.
const MAP_FRAME_X := 12.0
const MAP_FRAME_W := 640.0
const MAP_INSET := 9.0
const FOOTER_H := 70.0
const ZOOM_SIDE := 50.0
const MAP_MAX_ZOOM := 3.0
const MAP_STEP := 1.3
const PAN_STEP := 90.0
## The keys of the game, grouped, as the scripts read them (exterior_home.gd, room.gd, main_hud.gd, item_viewer.gd,
## symbol_puzzle.gd). Each entry: [keys, what they do].
const CONTROL_GROUPS := [
	["Moving about", [[["W", "A", "S", "D"], "Walk (or the arrow keys)"], [["Click"], "Walk to the spot clicked"]]],
	["Doing things", [[["E", "Enter"], "Interact, confirm"], [["Esc", "Right click"], "Pause menu, back"]]],
	["Screens", [[["J"], "Journal"], [["I"], "Inventory"], [["M"], "World map, in some places"]]],
	["Photos and letters", [[["R"], "Turn a photograph over"], [["1-9"], "Look at a marked detail"], [["Esc"], "Put it away"]]],
	["Puzzles", [[["1-3"], "Choose a mark"], [["Backspace"], "Take the last one back"], [["R"], "Start again"], [["T"], "Read it as text"]]],
]
const TIPS := [
	"Walk with W A S D, the arrows, or a click.",
	"Press E near someone or something to use it.",
	"Your objective is at the top left; a ! marks where it leads.",
	"Clues and items are in the Journal (J) and Inventory (I).",
]
const SLOT_PICTURE := Vector2(122, 76)
const AUTOSAVE_NOTE := "The game also saves itself separately."


# --- Map ----------------------------------------------------------------------------------------------------------------

static func map(m) -> void:
	if m.tab == "world":
		_world(m)
	else:
		_area(m)


## The whole world map inside a gold border, zoomed with + and - (or the wheel, or the + and - keys) and panned by dragging or
## with the arrow keys. The places found are marked, "you are here" in gold, and the place the
## objective leads to with a pin. "Open the World Map" travels there, only where the game lets the player walk onto it.
static func _world(m) -> void:
	var art := Kit.texture(MAP_ART)
	var border := Panel.new()
	border.name = "map_border"
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Kit.box(Color(0.12, 0.08, 0.05), Kit.GOLD_EDGE, 6, 10)
	style.shadow_color = Color(0.2, 0.1, 0.02, 0.45)
	style.shadow_size = 8
	border.add_theme_stylebox_override("panel", style)
	var map_size := art.get_size() if art != null else Vector2(1670, 941)
	var inner_w := MAP_FRAME_W - MAP_INSET * 2.0
	var frame_h := roundf(inner_w * map_size.y / map_size.x) + MAP_INSET * 2.0 + FOOTER_H
	var map_frame := Rect2(MAP_FRAME_X, maxf(16.0, (m.CONTENT_BOTTOM - frame_h) / 2.0), MAP_FRAME_W, frame_h)
	Kit.place(border, map_frame)
	m._right.add_child(border)
	var view := Control.new()
	view.name = "map_view"
	view.clip_contents = true
	view.focus_mode = Control.FOCUS_ALL
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	view.set_meta("own_arrows", true)
	var window := map_frame.grow(-MAP_INSET)
	window.size.y -= FOOTER_H
	Kit.place(view, window)
	m._right.add_child(view)
	var picture := UiKit.picture(art, false)
	picture.name = "map_picture"
	view.add_child(picture)
	if art != null and MapAccess.is_shown(GameData.locations.forest_cabin):
		# The cabin's clearing, once found: tied to the picture by its anchors, so it scales with the zoom.
		var clearing := UiKit.picture(load("res://assets/map/cabin_found.png"), false)
		clearing.name = "cabin_clearing"
		var area := Rect2(Vector2(176, 45) / map_size, clearing.texture.get_size() / map_size)
		clearing.anchor_left = area.position.x
		clearing.anchor_top = area.position.y
		clearing.anchor_right = area.end.x
		clearing.anchor_bottom = area.end.y
		picture.add_child(clearing)
	var marks := Control.new()
	marks.name = "map_marks"
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.size = view.size
	view.add_child(marks)
	var sid := Pages.scene_id(m)
	var state: Dictionary = SaveSystem.state
	var here_id := Facts.map_place(sid, state)
	var points: Array = []
	var here_at := Vector2(-1, -1)
	for place in Facts.discovered_places(state):
		var z = place.zone
		if z == null:
			continue
		var at := Vector2(z[0] + z[2] / 2.0, z[1] + z[3] / 2.0)
		var is_here: bool = place.id == here_id
		if is_here:
			here_at = at
		points.append({"kind": "here" if is_here else "known", "at": at, "name": str(place.name)})
	for place_id in Facts.next_map_places():
		var z = GameData.locations.get(place_id, {}).get("zone")
		if z != null and (state.get("discovered_locations", []) as Array).has(place_id) and place_id != here_id:
			points.append({"kind": "next", "at": Vector2(z[0] + z[2] / 2.0, z[1] + z[3] / 2.0), "name": ""})
	marks.set_meta("marks", points)
	if m.map_center.x < 0.0:
		m.map_center = here_at if here_at.x >= 0.0 else map_size / 2.0
	var apply := func(): _apply_map(m, view, picture, marks, map_size)
	marks.draw.connect(func(): _draw_marks(m, marks, view, map_size, points))
	view.gui_input.connect(func(event: InputEvent): _map_input(m, view, event, map_size, apply))
	view.focus_entered.connect(func(): style.border_color = Kit.GOLD_LIT)
	view.focus_exited.connect(func(): style.border_color = Kit.GOLD_EDGE)
	var holder := VBoxContainer.new()
	holder.name = "zoom_buttons"
	holder.add_theme_constant_override("separation", 8)
	var zoom_rect := Rect2(window.end.x - ZOOM_SIDE - 10.0, window.end.y - ZOOM_SIDE * 2.0 - 18.0, ZOOM_SIDE, ZOOM_SIDE * 2.0 + 8.0)
	Kit.place(holder, zoom_rect)
	m._right.add_child(holder)
	# The place names are kept clear of the buttons (in the picture's own pixels).
	marks.set_meta("keep_clear", Rect2(zoom_rect.position - window.position, zoom_rect.size).grow(6.0))
	for pair in [["zoom_in", "+", MAP_STEP], ["zoom_out", "–", 1.0 / MAP_STEP]]:
		var b := Kit.button(pair[1], "dark", 36)
		b.name = pair[0]
		b.custom_minimum_size = Vector2(ZOOM_SIDE, ZOOM_SIDE)
		b.add_theme_font_override("font", UiKit.bold_font())
		b.set_meta("column", 1)
		var factor: float = pair[2]
		b.pressed.connect(func():
			m.map_zoom = clampf(m.map_zoom * factor, 1.0, MAP_MAX_ZOOM)
			apply.call())
		holder.add_child(b)
	# Under the picture, inside the gold border: where the player is, and the way onto the world map where there is one.
	var footer := HBoxContainer.new()
	footer.name = "map_footer"
	footer.add_theme_constant_override("separation", 12)
	Kit.place(footer, Rect2(window.position.x + 10, window.end.y + 4, window.size.x - 20, FOOTER_H - 8))
	m._right.add_child(footer)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(30, 30)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func(): _draw_mark(dot, "here", Vector2(15, 15)))
	dot.visible = here_at.x >= 0.0
	footer.add_child(dot)
	# The same name as the "you are here" mark on the map (the map's place), else where the scene is.
	var here_name := UiData.location_name(here_id) if here_at.x >= 0.0 else Facts.place_name(sid, state)
	var scene: Node = m.get_tree().current_scene
	var can_travel: bool = scene != null and scene.scene_file_path != m.WORLD_MAP_SCENE and Facts.travel_allowed(scene)
	# Beside the travel button there is room for the place's name only; the gold dot is the map's own "you are here" mark.
	var prefix := ("Here: " if can_travel else "You are here: ") if here_at.x >= 0.0 else ""
	var here_label: Label = m._words(footer, prefix + here_name, 26, Kit.CREAM, true)
	here_label.name = "map_here"
	here_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	here_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	here_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	if can_travel:
		var travel: Button = m._action(footer, "Open the World Map", m._open_world_map)
		travel.name = "open_world_map"
		travel.add_theme_font_size_override("font_size", 26)
		travel.custom_minimum_size = Vector2(264, 52)
		travel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		travel.set_meta("column", 1)
	apply.call()


## The map's scale on the page: at zoom 1 the whole map fits the window, and each zoom step enlarges it.
static func _map_scale(m, view: Control, map_size: Vector2) -> float:
	return minf(view.size.x / map_size.x, view.size.y / map_size.y) * float(m.map_zoom)


## Scales and places the picture for the zoom and the centre (kept so the picture never leaves a gap it need not), and
## redraws the marks.
static func _apply_map(m, view: Control, picture: TextureRect, marks: Control, map_size: Vector2) -> void:
	var k := _map_scale(m, view, map_size)
	var half: Vector2 = view.size / (2.0 * k)
	var centre: Vector2 = m.map_center
	centre.x = map_size.x / 2.0 if half.x >= map_size.x / 2.0 else clampf(centre.x, half.x, map_size.x - half.x)
	centre.y = map_size.y / 2.0 if half.y >= map_size.y / 2.0 else clampf(centre.y, half.y, map_size.y - half.y)
	m.map_center = centre
	picture.size = map_size * k
	picture.position = view.size / 2.0 - m.map_center * k
	marks.set_meta("scale", k)
	marks.queue_redraw()
	var zoom_in: Button = m._right.find_child("zoom_in", true, false)
	var zoom_out: Button = m._right.find_child("zoom_out", true, false)
	if zoom_in != null:
		zoom_in.disabled = m.map_zoom >= MAP_MAX_ZOOM - 0.001
		zoom_out.disabled = m.map_zoom <= 1.001


static func _map_input(m, view: Control, event: InputEvent, map_size: Vector2, apply: Callable) -> void:
	var k := _map_scale(m, view, map_size)
	if event is InputEventMouseButton and event.pressed:
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_LEFT:
			view.grab_focus()
		elif button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			m.map_zoom = clampf(m.map_zoom * (MAP_STEP if button == MOUSE_BUTTON_WHEEL_UP else 1.0 / MAP_STEP), 1.0, MAP_MAX_ZOOM)
			apply.call()
			view.accept_event()
	elif event is InputEventMouseMotion and ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		m.map_center -= (event as InputEventMouseMotion).relative / k
		apply.call()
		view.accept_event()
	elif event is InputEventKey and event.pressed:
		var key := (event as InputEventKey).keycode
		var moves := {KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN}
		if moves.has(key):
			m.map_center += moves[key] * PAN_STEP / k
			apply.call()
			view.accept_event()
		elif key in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
			var inward: bool = key in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]
			m.map_zoom = clampf(m.map_zoom * (MAP_STEP if inward else 1.0 / MAP_STEP), 1.0, MAP_MAX_ZOOM)
			apply.call()
			view.accept_event()


static func _draw_marks(m, marks: Control, view: Control, map_size: Vector2, points: Array) -> void:
	var k := float(marks.get_meta("scale", 1.0))
	var origin: Vector2 = view.size / 2.0 - m.map_center * k
	var font := UiKit.bold_font()
	# Known places first, then the next stop, then "you are here" on top.
	for order in ["known", "next", "here"]:
		for point in points:
			if point.kind == order:
				_draw_mark(marks, order, origin + (point.at as Vector2) * k)
	# The names, "you are here" first: each over its mark, kept whole inside the picture and clear of the zoom buttons. A
	# name that would run into one already written goes under its mark, else is left out (its mark still shows).
	var taken: Array = [marks.get_meta("keep_clear", Rect2())]
	for order in ["here", "next", "known"]:
		for point in points:
			var at: Vector2 = origin + (point.at as Vector2) * k
			if point.kind != order or str(point.name) == "" or not Rect2(Vector2.ZERO, view.size).has_point(at):
				continue
			var w := font.get_string_size(point.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			var spot := Vector2.ZERO
			var found := false
			for y in [at.y - 24.0, at.y + 42.0]:
				if y - 22.0 < 2.0 or y + 6.0 > view.size.y - 2.0:
					continue
				var p := Vector2(clampf(at.x - w / 2.0, 6.0, view.size.x - w - 6.0), y)
				var box := Rect2(p.x - 3.0, p.y - 22.0, w + 6.0, 30.0)
				if taken.any(func(r): return (r as Rect2).intersects(box)):
					continue
				taken.append(box)
				spot = p
				found = true
				break
			if not found:
				continue
			marks.draw_string_outline(font, spot, point.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0.1, 0.06, 0.03, 0.9))
			marks.draw_string(font, spot, point.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Kit.GOLD_LIT if order == "here" else Kit.CREAM)


static func _draw_mark(canvas: CanvasItem, kind: String, at: Vector2) -> void:
	match kind:
		"here":
			canvas.draw_circle(at, 15.0, Color(0, 0, 0, 0.35))
			canvas.draw_circle(at, 13.0, Kit.GOLD_FILL)
			canvas.draw_arc(at, 13.0, 0, TAU, 24, Kit.DARK_INK, 3.5, true)
			canvas.draw_circle(at, 5.0, Kit.DARK_INK)
		"next":
			var art := Kit.texture(Pages.PIN)
			if art != null:
				canvas.draw_texture_rect(art, Rect2(at - Vector2(17, 32), Vector2(34, 34)), false)
		_:
			canvas.draw_circle(at, 9.0, Kit.CREAM)
			canvas.draw_arc(at, 9.0, 0, TAU, 16, Kit.DARK_INK, 3.0, true)


## The section map of the part of town the player is in (SectionMap): its places, the ways between them green or red, and a pin where
## he is. Where there is none (the world map), an honest note and the buildings he has been inside.
static func _area(m) -> void:
	m._title("Area Map")
	var section := SectionMap.for_scene(Pages.scene_id(m))
	if section.is_empty():
		var column: VBoxContainer = m._scrolling(Rect2(40, 84, 584, m.CONTENT_BOTTOM - 84))
		var note: Label = Pages.centred(Pages.italic(m, column, "There is no area map here. It shows the part of town you are in, and the ways that are open.", Kit.INK_SOFT, 28))
		note.name = "map_note"
		var known := _known_plans(Facts.world(SaveSystem.state))
		if not known.is_empty():
			Pages.section(m, column, "Buildings you have been inside")
			for entry in known:
				Pages.icon_line(m, column, UiAssets.ICON_HOME, entry)
		return
	var drawing := _section_drawing(section, Vector2(612, 356))
	drawing.position = Vector2(26, 84)
	m._right.add_child(drawing)
	var column: VBoxContainer = m._scrolling(Rect2(40, 84 + drawing.size.y + 12, 584, m.CONTENT_BOTTOM - 96 - drawing.size.y))
	column.add_theme_constant_override("separation", 4)
	Pages.italic(m, column, "Green ways are open, red ones are blocked.", Kit.INK_SOFT, 24)
	for room in section.rooms:
		if not (room.shown and room.named):
			continue
		var current: bool = room.id == section.here
		Pages.icon_line(m, column, Pages.PIN if current else UiAssets.ICON_HOME, str(room.name) + ("  (you are here)" if current else ""), Kit.INK if current else Kit.INK_SOFT, current)


static func _section_drawing(section: Dictionary, side: Vector2) -> Control:
	var canvas := Control.new()
	canvas.name = "plan_drawing"
	canvas.custom_minimum_size = side
	canvas.size = side
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A large section is drawn without its names; they are in the list under it.
	var large: bool = section.rooms.size() > 12
	canvas.draw.connect(func():
		canvas.draw_style_box(Kit.box(Color(0.12, 0.08, 0.05), Kit.GOLD_EDGE, 4, 10), Rect2(Vector2.ZERO, side))
		SectionMap.paint(canvas, section, Rect2(Vector2.ZERO, side).grow(-8.0), 15 if large else 17, 0.0, not large))
	return canvas


## The buildings with a plan that the player has been inside, with the rooms they have entered: "Home: Ground floor, Upstairs
## bedroom", "Café".
static func _known_plans(world: Dictionary) -> Array:
	var visited: Array = world.get("visited_scenes", []) + world.get("rooms_visited", [])
	var out: Array = []
	var plans: Dictionary = FloorPlan._data().get("plans", {})
	for plan_id in plans:
		var rooms: Array = plans[plan_id].get("rooms", [])
		# Only the rooms the player has been in are named; a building whose one room has its own name is said once.
		var names := PackedStringArray()
		for room in rooms:
			if visited.has(str(room.get("scene", ""))) or visited.has(str(room.get("id", ""))):
				names.append(str(room.get("name", room.get("id", ""))))
		var building := str(plans[plan_id].get("name", plan_id))
		if names.is_empty():
			# Home is the player's own house, lived in from the first scene.
			if plan_id == "home":
				out.append(building)
		elif names.size() == 1 and names[0] == building:
			out.append(building)
		else:
			out.append("%s:  %s" % [building, ", ".join(names)])
	return out


# --- Game management ----------------------------------------------------------------------------------------------------

## A save as a card in one row: a picture of the place it was saved in, the chapter, its name with the place and the day, the date and time,
## and at the end the button that saves into it or loads it. An empty slot says so.
static func slot_card(m, parent: Control, slot: int, button_text: String, action: Callable) -> Button:
	var panel := PanelContainer.new()
	panel.name = "save_card_%d" % slot
	var style := Kit.box(Color(0.97, 0.84, 0.52, 0.5), Color("#b8862e"), 2, 10)
	style.set_content_margin_all(4)
	style.content_margin_right = 12
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var saved := Facts.saved_state(slot)
	var thumb := PanelContainer.new()
	var frame_style := Kit.box(Color("#f6ecd6"), Color(0.48, 0.33, 0.17, 0.7), 2, 4)
	frame_style.set_content_margin_all(3)
	thumb.add_theme_stylebox_override("panel", frame_style)
	thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(thumb)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	if saved.is_empty():
		var blank := ColorRect.new()
		blank.color = Color(0.55, 0.4, 0.22, 0.15)
		blank.custom_minimum_size = SLOT_PICTURE
		thumb.add_child(blank)
		m._words(words, Facts.slot_name(slot), 26, Kit.INK, true).name = "slot_title"
		Pages.italic(m, words, "Empty").name = "slot_empty"
	else:
		var info := Facts.summary(saved)
		var picture := Facts.picture_of_place(str(saved.get("current_location", "home")))
		var art := UiKit.picture(Kit.crop(picture[0], picture[1], 400))
		art.name = "slot_picture"
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.clip_contents = true
		art.custom_minimum_size = SLOT_PICTURE
		thumb.add_child(art)
		var when := Facts.date_and_time(Facts.saved_at(slot))
		for line in [["slot_title", "%s   ·   Day %d" % [Facts.slot_name(slot), info.day], 26, Kit.INK, true],
				["slot_place", "Ch. %d  ·  %s" % [int(saved.get("current_chapter", 1)), info.place], 26, Kit.INK, false],
				["slot_time", "%s   %s" % [when[0], when[1]], 26, Kit.INK_SOFT, false]]:
			var label: Label = m._words(words, line[1], line[2], line[3], line[4])
			label.name = line[0]
			label.autowrap_mode = TextServer.AUTOWRAP_OFF
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var b: Button = m._action(row, button_text, action)
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(118, 52)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## Save Game: the four slots. Load Game: the autosave, then the four slots. A line at the foot says what was just done.
static func game(m) -> void:
	var slot: int = m.asked_slot
	if m.confirming == "load":
		question_card(m, "Load this save?" if slot == 0 else "Load slot %d?" % slot, ["Progress since you last saved will be lost."], "Load", m._confirmed)
		return
	if m.confirming == "replace":
		var info := Facts.summary(Facts.saved_state(slot))
		question_card(m, "Replace slot %d?" % slot, ["It holds %s, %s, Day %d." % [str(info.chapter).get_slice(" – ", 0), info.place, info.day], "This game will be saved over it."], "Replace", m._confirmed)
		return
	var saving: bool = m.tab == "save"
	m._title("Save Game" if saving else "Load Game")
	var column: VBoxContainer = m._scrolling(Rect2(30, 84, 604, m.CONTENT_BOTTOM - 84 - 40))
	column.add_theme_constant_override("separation", 4)
	for i in range(1 if saving else 0, SaveSystem.SLOTS + 1):
		var b := slot_card(m, column, i, "Save" if saving else "Load", m._save_game.bind(i) if saving else m._ask.bind("load", i))
		b.name = ("save_button_%d" if saving else "load_button_%d") % i
		b.disabled = not saving and Facts.saved_state(i).is_empty()
	# Made at its full width: a wrapping line that starts with none would be as tall as its letters are many.
	var foot := UiKit.label(26, Kit.INK_HEADING if m._status != "" else Kit.INK_SOFT)
	foot.name = "status"
	foot.text = m._status if m._status != "" else (AUTOSAVE_NOTE if saving else "Loading asks first.")
	foot.add_theme_font_override("font", UiKit.bold_font() if m._status != "" else UiKit.italic_font())
	foot.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	Pages.centred(foot)
	Kit.place(foot, Rect2(30, m.CONTENT_BOTTOM - 38, 604, 38))
	m._right.add_child(foot)


# --- Leaving ------------------------------------------------------------------------------------------------------------

## A question on a card in the middle of the parchment: a small sketch at the top, the question, what it means, and Cancel
## (dark, back to where the player was) beside the button that does it (gold).
static func question_card(m, question: String, lines: Array, yes_text: String, yes: Callable) -> Control:
	var card := Panel.new()
	card.name = "question_card"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Kit.box(Color(0.98, 0.92, 0.78, 0.94), Color(0.55, 0.38, 0.2, 0.7), 2, 16)
	style.shadow_color = Color(0.25, 0.14, 0.04, 0.35)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 4)
	card.add_theme_stylebox_override("panel", style)
	Kit.place(card, Rect2(50, 40, 564, 470))
	m._right.add_child(card)
	# The sketch, the question, what it means and the buttons, as one block centred in the card.
	var words := VBoxContainer.new()
	words.name = "question_words"
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 10)
	Kit.place(words, Rect2(18, 12, 528, 446))
	card.add_child(words)
	var sketch := Kit.house_sketch(Vector2(280, 130))
	sketch.name = "question_sketch"
	sketch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	words.add_child(sketch)
	Pages.centred(m._words(words, question, 38, Kit.INK, true)).name = "question"
	for i in lines.size():
		var line: Label = Pages.centred(m._words(words, str(lines[i]), 26, Kit.INK if i == 0 else Kit.INK_HEADING))
		line.name = "explain_%d" % i
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 12)
	words.add_child(gap)
	var row := HBoxContainer.new()
	row.name = "question_buttons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	words.add_child(row)
	var cancel: Button = m._action(row, "Cancel", m.go_back, false, "dark")
	cancel.name = "cancel_button"
	cancel.custom_minimum_size = Vector2(200, 62)
	var ok: Button = m._action(row, yes_text, yes)
	ok.name = "confirm_button"
	ok.custom_minimum_size = Vector2(220, 62)
	return card


static func leave(m) -> void:
	if m.tab == "menu":
		question_card(m, "Return to Main Menu?", ["Your current progress will be saved.", "You will return to the title screen."], "Main Menu", m._confirmed)
		return
	var lines := ["Are you sure you want to close the game?"]
	var stamp := Facts.saved_at()
	if stamp == 0:
		lines.append("Nothing has been saved yet: all of this game would be lost.")
	else:
		var lost := Facts.since_save(SaveSystem.state, Facts.saved_state())
		var when := "Last saved %s (%s)." % [Facts.date_and_time(stamp)[1], Facts.ago(stamp)]
		lines.append(when + (" Nothing new since then." if lost.is_empty() else " Not saved since then: " + ", ".join(PackedStringArray(lost)) + "."))
	var card := question_card(m, "Exit Evervale?", lines, "Exit", m._confirmed)
	card.find_child("explain_1", true, false).name = "since_save"


# --- Settings -----------------------------------------------------------------------------------------------------------

static func settings(m) -> void:
	match m.tab:
		"audio": _audio(m)
		"graphics": _graphics(m)
		"controls": _controls(m)
		"gameplay": _gameplay(m)


## A row for each audio bus the game has (it has the Master bus): an icon, its name, a gold slider and the percentage.
static func _audio(m) -> void:
	m._title("Audio Settings")
	var column: VBoxContainer = m._scrolling(Rect2(30, 100, 604, m.CONTENT_BOTTOM - 100))
	column.add_theme_constant_override("separation", 18)
	for bus in AudioServer.bus_count:
		var row := Pages.hrow(column, 14)
		row.name = "bus_%d" % bus
		var mark := Control.new()
		mark.custom_minimum_size = Vector2(44, 44)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.draw.connect(func(): Kit.draw_icon(mark, "audio", Vector2(0, 22), 40, Kit.INK))
		row.add_child(mark)
		var label: Label = Pages.nowrap(m._words(row, "%s Volume" % AudioServer.get_bus_name(bus), 28, Kit.INK))
		label.custom_minimum_size = Vector2(190, 0)
		var slider := HSlider.new()
		slider.name = "volume_slider" if bus == 0 else "volume_slider_%d" % bus
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = round(m._bus_volume(bus) * 100.0)
		slider.custom_minimum_size = Vector2(230, 48)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.set_meta("own_arrows", true)
		Kit.style_slider(slider)
		row.add_child(slider)
		var percent: Label = Pages.nowrap(m._words(row, "%d%%" % int(slider.value), 28, Kit.INK, true))
		percent.name = "volume_label" if bus == 0 else "volume_label_%d" % bus
		percent.custom_minimum_size = Vector2(76, 0)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		m._volume_labels[bus] = percent
		slider.value_changed.connect(m._on_volume_changed.bind(bus))
	var note := "One volume for all of Evervale's sound, the title music included." if AudioServer.bus_count == 1 else ""
	if note != "":
		Pages.centred(Pages.italic(m, column, note + " Left and Right on the slider change it in small steps."))


static func _graphics(m) -> void:
	m._title("Graphics")
	var column: VBoxContainer = m._scrolling(Rect2(40, 96, 584, m.CONTENT_BOTTOM - 96))
	column.add_theme_constant_override("separation", 16)
	var fullscreen := _switch("fullscreen", "Fullscreen", m._saved_fullscreen())
	fullscreen.toggled.connect(m._on_fullscreen_toggled)
	column.add_child(fullscreen)
	var vsync := _switch("vsync", "Vertical sync (smoother, no tearing)", m._saved_vsync())
	vsync.toggled.connect(m._on_vsync_toggled)
	column.add_child(vsync)
	Pages.section(m, column, "Window size")
	var windowed: bool = not m._saved_fullscreen()
	var sizes := HFlowContainer.new()
	sizes.name = "window_sizes"
	sizes.add_theme_constant_override("h_separation", 12)
	sizes.add_theme_constant_override("v_separation", 12)
	column.add_child(sizes)
	var now := DisplayServer.window_get_size()
	for preset in m._window_presets():
		var b := Kit.button("%d × %d" % [preset.x, preset.y], "pill", 26)
		b.name = "size_%dx%d" % [preset.x, preset.y]
		b.custom_minimum_size = Vector2(170, 52)
		b.disabled = not windowed
		Kit.set_selected(b, windowed and now == preset)
		b.pressed.connect(m._on_window_size.bind(preset))
		sizes.add_child(b)
	Pages.italic(m, column, "The picture keeps its shape at any size." if windowed else "Window sizes apply in a window: turn Fullscreen off to choose one.")


## A switch with its words: gold with the knob at the right when on.
static func _switch(switch_name: String, text: String, on: bool) -> CheckButton:
	var switch := CheckButton.new()
	switch.name = switch_name
	switch.text = text
	switch.add_theme_font_override("font", UiKit.font())
	switch.add_theme_font_size_override("font_size", 28)
	for colour_name in Kit.FONT_COLOURS:
		switch.add_theme_color_override(colour_name, Kit.INK)
	var on_art := Kit.switch_texture(true)
	var off_art := Kit.switch_texture(false)
	for icon_name in ["checked", "checked_mirrored"]:
		switch.add_theme_icon_override(icon_name, on_art)
	for icon_name in ["unchecked", "unchecked_mirrored"]:
		switch.add_theme_icon_override(icon_name, off_art)
	switch.add_theme_constant_override("h_separation", 20)
	# Room round the words and the switch, so the keyboard's outline does not touch them.
	var none := StyleBoxEmpty.new()
	none.content_margin_left = 14
	none.content_margin_right = 14
	none.content_margin_top = 8
	none.content_margin_bottom = 8
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		switch.add_theme_stylebox_override(state, none)
	switch.add_theme_stylebox_override("focus", Kit.box(Color(0, 0, 0, 0), Kit.INK_HEADING, 3, 10))
	switch.button_pressed = on
	return switch


static func _controls(m) -> void:
	m._title("Controls")
	var column: VBoxContainer = m._scrolling(Rect2(30, 80, 604, m.CONTENT_BOTTOM - 80))
	column.add_theme_constant_override("separation", 10)
	for group in CONTROL_GROUPS:
		Pages.section(m, column, group[0])
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 8)
		column.add_child(grid)
		for pair in group[1]:
			var keys := HBoxContainer.new()
			keys.add_theme_constant_override("separation", 6)
			keys.custom_minimum_size = Vector2(230, 0)
			grid.add_child(keys)
			for key in pair[0]:
				keys.add_child(_key_chip(str(key)))
			var label: Label = m._words(grid, pair[1], 26, Kit.INK)
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


static func _key_chip(text: String) -> Control:
	var chip := PanelContainer.new()
	var style := Kit.box(UiKit.KEYCAP_FILL, UiKit.KEYCAP_EDGE, 3, 6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	chip.add_theme_stylebox_override("panel", style)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiKit.label(26, UiKit.KEYCAP_INK)
	label.add_theme_font_override("font", UiKit.bold_font())
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.add_child(label)
	return chip


## The walking speed (Normal, Fast, Sonic: gold pill for the chosen one), then a few tips on how to play.
static func _gameplay(m) -> void:
	m._title("Gameplay")
	var column: VBoxContainer = m._scrolling(Rect2(30, 80, 604, m.CONTENT_BOTTOM - 80))
	column.add_theme_constant_override("separation", 10)
	Pages.section(m, column, "Walk speed")
	var choices := HBoxContainer.new()
	choices.name = "walk_speeds"
	choices.add_theme_constant_override("separation", 12)
	column.add_child(choices)
	var pills := {}
	for entry in HudEvents.WALK_SPEEDS:
		var b := Kit.button(entry[1], "pill", 26)
		b.name = "walk_" + entry[0]
		b.custom_minimum_size = Vector2(170, 52)
		Kit.set_selected(b, HudEvents.walk_speed == entry[0])
		b.pressed.connect(m._on_walk_speed.bind(entry[0], pills))
		choices.add_child(b)
		pills[entry[0]] = b
	Pages.italic(m, column, "Fast is 1.6 times, Sonic 2.8 times Normal.")
	Pages.section(m, column, "How to play")
	for tip in TIPS:
		var row := Pages.hrow(column, 12)
		var mark := Pages.icon(UiAssets.DIAMOND, 16)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mark.custom_minimum_size = Vector2(16, 30)
		row.add_child(mark)
		m._words(row, tip, 26, Kit.INK)
