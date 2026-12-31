extends RefCounted
## The right page of the pause menu (pause_menu.gd) for the root (the pinned photograph and the current objective), the
## Journal (Story, Missions, Discoveries, Notes) and the Inventory (a grid of slots and the chosen item). Each builder fills the
## menu's right page with what the game really holds (see pause_menu_facts.gd for the spoiler rule). The menu passes itself
## as `m`: its small builders (_title, _scrolling, _words, _entry, _checkbox, _action, _empty) and its actions are used from
## here. The Map, Game Management, Settings and Leave Game pages are in pause_menu_more.gd. Loaded by preload path.

const Kit = preload("res://scripts/ui/pause_menu_kit.gd")
const Facts = preload("res://scripts/ui/pause_menu_facts.gd")

const PIN := UiAssets.DIR + "Icons/icon_map_pin.png"
const LAVENDER := "res://assets/items/garden_lavender.png"
const SLOT := 114.0
const SLOT_GAP := 12.0
const GRID_COLUMNS := 3
const GRID_ROWS := 4


# --- Small builders -----------------------------------------------------------------------------------------------------

static func icon(path: String, side: float) -> TextureRect:
	var art := UiKit.picture(Kit.texture(path) if path != "" else null)
	art.custom_minimum_size = Vector2(side, side)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return art


static func hrow(parent: Control, separation := 12) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", separation)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	return row


static func vcol(parent: Control, separation := 4) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", separation)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(col)
	return col


## A heading for a part of a page: a small gold diamond, then the words.
static func section(m, parent: Control, text: String) -> Label:
	var row := hrow(parent, 10)
	row.add_child(icon(UiAssets.DIAMOND, 18))
	return m._words(row, text, 30, Kit.INK_HEADING, true)


static func italic(m, parent: Control, text: String, colour: Color = Kit.INK_SOFT, font_size := 26) -> Label:
	var label: Label = m._words(parent, text, font_size, colour)
	label.add_theme_font_override("font", UiKit.italic_font())
	return label


static func centred(label: Label) -> Label:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## A soft band of paper with a thin brown edge (gold-lit when `lit`). Returns the column inside it.
static func band(parent: Control, band_name: String, lit := false, margin := 14) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.name = band_name
	var style := Kit.box(Color(0.97, 0.82, 0.48, 0.55) if lit else Color(1, 0.96, 0.84, 0.5),
		Color("#b8862e") if lit else Color(0.48, 0.33, 0.17, 0.4), 2, 10)
	style.set_content_margin_all(margin)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 6)
	panel.add_child(inside)
	return inside


## A picture in a thin frame, for a clue card or a photograph.
static func framed(path: String, side: Vector2) -> Control:
	var panel := PanelContainer.new()
	var style := Kit.box(Color(0.98, 0.93, 0.8), Color(0.48, 0.33, 0.17, 0.8), 2, 4)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := UiKit.picture(Kit.texture(path) if path != "" else null)
	art.custom_minimum_size = side
	panel.add_child(art)
	return panel


## An icon and words on one line.
static func icon_line(m, parent: Control, path: String, text: String, colour: Color = Kit.INK, bold := false) -> Label:
	var row := hrow(parent, 10)
	row.add_child(icon(path, 34))
	var label: Label = m._words(row, text, 26, colour, bold)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## A checkbox and words on one line.
static func tick_line(m, parent: Control, text: String, ticked: bool, colour: Color = Kit.INK, font_size := 28, bold := false) -> HBoxContainer:
	var row := hrow(parent, 14)
	row.add_child(m._checkbox(ticked))
	var label: Label = m._words(row, text, font_size, colour, bold)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return row


## A label that sits on one line beside others and takes only the room its words need.
static func nowrap(label: Label) -> Label:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_horizontal = Control.SIZE_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


static func scene_id(m) -> String:
	var scene: Node = m.get_tree().current_scene
	return SectionMap.id_of(scene)


## A photograph print: a cream paper border with a soft shadow, the picture inside, turned by `turn` radians.
static func print_card(parent: Control, print_name: String, picture: Texture2D, rect: Rect2, turn: float) -> Control:
	var card := Panel.new()
	card.name = print_name
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := Kit.box(Color("#f6ecd6"), Color(0.55, 0.42, 0.26, 0.6), 1, 3)
	style.shadow_color = Color(0.15, 0.08, 0.02, 0.4)
	style.shadow_size = 10
	style.shadow_offset = Vector2(3, 5)
	card.add_theme_stylebox_override("panel", style)
	Kit.place(card, rect)
	card.pivot_offset = rect.size / 2.0
	card.rotation = turn
	var art := UiKit.picture(picture)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	Kit.place(art, Rect2(12, 12, rect.size.x - 24, rect.size.y - 24))
	card.add_child(art)
	parent.add_child(card)
	return card


# --- The root: the current objective, with a photograph of its place -----------------------------------------------------

static func root(m) -> void:
	var right: Control = m._right
	var title := str(m.objective.get("title", ""))
	var picture := Facts.picture_of_objective(title, scene_id(m), SaveSystem.state)
	var heading := Kit.flourish_title("Current Objective", 32, 600, 44)
	heading.name = "objective_heading"
	heading.position = Vector2(32, -4)
	right.add_child(heading)
	var pinned := Control.new()
	pinned.name = "photo"
	pinned.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(pinned)
	var words := str(m.objective.get("description", ""))
	var count := Facts.counter(words)
	var hint := Facts.without_counter(words)
	# The places of the house to look at (house_inspection.gd). Their list, like a long hint, needs room: the photograph is smaller.
	var places: Array = m.places if SaveSystem.state.world_state.get("house_task", "") != "done" else []
	var tall := 246.0 if places.is_empty() and hint.length() <= 90 and (title + count).length() <= 32 else 196.0
	var wide := roundf((tall - 24.0) * 640.0 / 368.0) + 24.0
	var left := (664.0 - wide) / 2.0
	# A blank print behind, turned further, then the photograph, a paper clip and a lavender sprig.
	print_card(pinned, "photo_back", null, Rect2(left + 6, 56, wide - 12, tall - 8), -0.05)
	print_card(pinned, "photo_front", Kit.crop(picture[0], picture[1]), Rect2(left, 50, wide, tall), 0.03)
	var clip := Kit.paper_clip(76.0)
	clip.position = Vector2(left + wide - 62, 30)
	clip.rotation = 0.12
	pinned.add_child(clip)
	var sprig := UiKit.picture(Kit.texture(LAVENDER))
	sprig.name = "lavender"
	Kit.place(sprig, Rect2(left + wide - 50, tall - 48, 110, 110))
	sprig.pivot_offset = Vector2(55, 55)
	sprig.rotation = -0.55
	pinned.add_child(sprig)
	var column: VBoxContainer = m._scrolling(Rect2(40, 66 + tall, 584, m.CONTENT_BOTTOM - 66 - tall))
	column.add_theme_constant_override("separation", 8)
	var inside := band(column, "objective_card", false, 12)
	if title == "":
		m._empty(inside, "No objective right now. Take a look around.")
		return
	tick_line(m, inside, title + ("   " + count if count != "" else ""), bool(m.objective.get("complete", false)), Kit.INK, 32 if places.is_empty() else 29, true).name = "objective_row"
	if not places.is_empty():
		# The places to look at, two to a line.
		var grid := GridContainer.new()
		grid.name = "places"
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 0)
		inside.add_child(grid)
		for place in places:
			var seen := bool(place.get("seen", false))
			tick_line(m, grid, str(place.get("label", "")), seen, Kit.INK_SOFT if seen else Kit.INK, 22).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	if hint != "":
		m._words(inside, hint, 26, Kit.INK).name = "objective_hint"
	var stops := Facts.next_stops()
	if not stops.is_empty():
		var here := Facts.at_next_stop(scene_id(m))
		icon_line(m, inside, PIN, ("You are here: " if here else "Go to: ") + ", ".join(PackedStringArray(stops)), Kit.INK_HEADING, true).name = "next_stop"


# --- Journal ------------------------------------------------------------------------------------------------------------

static func journal(m) -> void:
	var state: Dictionary = SaveSystem.state
	match m.tab:
		"story": _story(m, state)
		"missions": _missions(m, state)
		"discoveries": _discoveries(m, state)
		"notes": _notes(m, state)


## The chapter as a pencil sketch of a house (drawn), its name, and the story so far in the journal's words.
static func _story(m, state: Dictionary) -> void:
	m._title("Story")
	var sketch := Kit.house_sketch(Vector2(300, 140))
	sketch.name = "story_sketch"
	sketch.position = Vector2(182, 70)
	m._right.add_child(sketch)
	var chapter := int(state.get("current_chapter", 1))
	var name := Facts.chapter_name(chapter)
	var heading := UiKit.label(36, Kit.INK)
	heading.name = "chapter_name"
	heading.add_theme_font_override("font", UiKit.bold_font())
	heading.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	heading.text = name if name != "" else "Chapter %02d" % chapter
	centred(heading)
	m._right.add_child(heading)
	Kit.place(heading, Rect2(0, 212, 664, 48))
	var column: VBoxContainer = m._scrolling(Rect2(40, 264, 584, m.CONTENT_BOTTOM - 264))
	column.add_theme_constant_override("separation", 12)
	var told := Facts.story(state)
	if told.is_empty():
		m._empty(column, "Your story has only just begun. Settle into the new house and see where it leads.")
		return
	for part in told:
		var text := str(part.text)
		if text == "":
			continue
		var paragraph: Label = centred(m._words(column, text, 26, Kit.INK))
		if part.active:
			paragraph.name = "story_active"
			paragraph.add_theme_font_override("font", UiKit.italic_font())
			paragraph.add_theme_color_override("font_color", Kit.INK_HEADING)


## The missions: Active (the steps of the one under way reached so far, the step on now in gold with its count) or Completed.
static func _missions(m, state: Dictionary) -> void:
	m._title("Missions")
	var toggles := HBoxContainer.new()
	toggles.name = "mission_toggles"
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	toggles.add_theme_constant_override("separation", 22)
	Kit.place(toggles, Rect2(0, 80, 664, 54))
	m._right.add_child(toggles)
	for pair in [["active", "Active"], ["completed", "Completed"]]:
		var pill := Kit.button(pair[1], "pill", 28)
		pill.name = "view_" + str(pair[0])
		pill.custom_minimum_size = Vector2(196, 52)
		Kit.set_selected(pill, m.mission_view == pair[0])
		pill.pressed.connect(m.select_missions.bind(str(pair[0])))
		toggles.add_child(pill)
	var column: VBoxContainer = m._scrolling(Rect2(34, 150, 596, m.CONTENT_BOTTOM - 150))
	column.add_theme_constant_override("separation", 10)
	if m.mission_view == "completed":
		var done := Facts.completed_main(state) + Facts.completed_side(state)
		if done.is_empty():
			m._empty(column, "No completed missions yet.")
			return
		var list := vcol(column, 10)
		list.name = "completed_list"
		for id in done:
			tick_line(m, list, Facts.mission_title(id), true, Kit.INK_SOFT)
		return
	_active_mission(m, column)
	for side in Facts.side_progress():
		centred(italic(m, column, "Side quest: " + str(side.title), Kit.INK_HEADING, 26)).name = "side_title"
		var card := band(column, "side_step", true, 10)
		tick_line(m, card, str(side.step), false, Kit.INK, 28, true)
		italic(m, card, str(side.description))


## The steps of the story's mission that is under way.
static func _active_mission(m, column: VBoxContainer) -> void:
	var progress := Facts.mission_progress()
	if progress.is_empty():
		m._empty(column, "No mission is under way right now.")
		return
	centred(italic(m, column, str(progress.title), Kit.INK_HEADING, 28)).name = "mission_title"
	if (progress.steps as Array).is_empty():
		m._empty(column, "The first step is just ahead.")
		return
	var list := vcol(column, 10)
	list.name = "active_list"
	for step in progress.steps:
		if step.current:
			var lit := band(list, "current_step", true, 10)
			var text := str(step.title) + ("   " + str(step.counter) if str(step.counter) != "" else "")
			tick_line(m, lit, text, false, Kit.INK, 28, true)
			if str(step.description) != "":
				italic(m, lit, str(step.description))
		else:
			tick_line(m, list, str(step.title), bool(step.done), Kit.INK_SOFT if step.done else Kit.INK)


static func _discoveries(m, state: Dictionary) -> void:
	m._title("Discoveries")
	var column: VBoxContainer = m._scrolling(Rect2(30, 80, 604, m.CONTENT_BOTTOM - 80))
	var found := Facts.clues(state)
	var pictures := Facts.photos(state)
	if found.is_empty() and pictures.is_empty():
		m._empty(column, "Nothing found yet. Keep your eyes open: clues and photographs you find are kept here.")
	if not found.is_empty():
		section(m, column, "Clues")
		for clue in found:
			_card_row(m, column, clue, "")
	if not pictures.is_empty():
		section(m, column, "Photographs")
		for photo in pictures:
			_card_row(m, column, photo, "view")
	var places := Facts.discovered_places(state)
	section(m, column, "Places")
	var grid := GridContainer.new()
	grid.name = "places"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(grid)
	for place in places:
		var label := icon_line(m, grid, PIN, str(place.name))
		label.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL


## A clue or a photograph as a card: its picture, title, what was seen and how far it has been looked at. A photograph has View.
static func _card_row(m, column: VBoxContainer, record: Dictionary, action: String) -> void:
	var inside := band(column, "found_" + str(record.id), false, 10)
	var row := hrow(inside, 14)
	row.add_child(framed(str(record.image), Vector2(96, 96)))
	var text := vcol(row, 4)
	m._words(text, str(record.title), 28, Kit.INK, true)
	if str(record.body) != "":
		m._words(text, str(record.body), 26, Kit.INK_SOFT)
	if str(record.status) in ["examined", "connected", "resolved"]:
		italic(m, text, str(record.status).capitalize(), Kit.INK_HEADING)
	if action == "view":
		var view: Button = m._action(text, "View", m._view_photo.bind(str(record.id)), false, "dark")
		view.name = "view_" + str(record.id)
		view.custom_minimum_size = Vector2(150, 52)
		view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


static func _notes(m, state: Dictionary) -> void:
	m._title("Notes")
	var column: VBoxContainer = m._scrolling(Rect2(30, 80, 604, m.CONTENT_BOTTOM - 80))
	var people := Facts.people(state)
	var heard := Facts.memories(state)
	var rumours := Facts.rumours(state)
	var favours := Facts.favours(state)
	var leads := Facts.leads(state)
	var solved := Facts.puzzles_solved(state)
	var fish := Facts.fishing(state)
	if people.is_empty() and heard.is_empty() and rumours.is_empty() and favours.is_empty() and leads.is_empty() and solved.is_empty() and fish.is_empty():
		m._empty(column, "Nothing written yet. Talk to the townsfolk: what you learn from them is noted here.")
		return
	if not people.is_empty():
		section(m, column, "People you know")
		var grid := GridContainer.new()
		grid.name = "people"
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18)
		grid.add_theme_constant_override("v_separation", 8)
		column.add_child(grid)
		# Trust is the game's own number (it has no top), so it is said as it is, not drawn on a made-up scale.
		for person in people:
			var name: Label = m._words(grid, str(person.name), 28, Kit.INK, true)
			name.size_flags_horizontal = Control.SIZE_FILL
			name.custom_minimum_size = Vector2(220, 0)
			var words: Label = m._words(grid, "Trust +%d" % int(person.trust) if int(person.trust) > 0 else "Just met", 26, Kit.INK_SOFT)
			words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if not heard.is_empty():
		section(m, column, "What the village remembers")
		for memory in heard:
			m._entry(column, str(memory.who), "“%s”" % str(memory.text))
	if not rumours.is_empty():
		section(m, column, "From the noticeboard")
		for rumour in rumours:
			var text := vcol(column, 2)
			italic(m, text, str(rumour.tag).capitalize(), Kit.INK_HEADING)
			m._words(text, str(rumour.text), 26, Kit.INK)
	if not favours.is_empty():
		section(m, column, "Favours")
		for favour in favours:
			var who := ("  (for %s)" % favour.giver) if str(favour.giver) != "" else ""
			tick_line(m, column, str(favour.title) + who, bool(favour.done), Kit.INK if not favour.done else Kit.INK_SOFT, 26)
	if not fish.is_empty():
		section(m, column, "Fishing")
		italic(m, column, str(fish.standing), Kit.INK_HEADING)
		for one in fish.caught:
			icon_line(m, column, str(one.icon), str(one.text))
	if not leads.is_empty():
		section(m, column, "Leads")
		for lead in leads:
			icon_line(m, column, PIN, str(lead))
	if not solved.is_empty():
		section(m, column, "Puzzles solved")
		for title in solved:
			tick_line(m, column, str(title), true, Kit.INK, 26)


# --- Inventory ----------------------------------------------------------------------------------------------------------

## The items of the chosen kind, for the Inventory page.
static func listed_items(m) -> Array:
	return Facts.items(SaveSystem.state).filter(func(entry): return m.tab == "all" or entry.category == m.tab)


## The items of the chosen kind as a grid of square slots (three across, as many rows as needed, empty slots faint), each with
## its icon and a count when there is more than one; beside it the chosen item: its picture, name, kind and words, and under
## them (always in view) Read for a document, View for anything else that can be looked at, and Open for a box.
static func inventory(m) -> void:
	var listed := listed_items(m)
	var ids := listed.map(func(entry): return entry.id)
	if not listed.is_empty() and not ids.has(m.selected_item):
		m.selected_item = ids[0]
	var scroll := ScrollContainer.new()
	scroll.name = "scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var grid_w := GRID_COLUMNS * SLOT + (GRID_COLUMNS - 1) * SLOT_GAP
	var area := Rect2(24, 24, grid_w + 16, m.CONTENT_BOTTOM - 24)
	Kit.place(scroll, area)
	m._right.add_child(scroll)
	Kit.style_scroll(scroll)
	var grid := GridContainer.new()
	grid.name = "item_grid"
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", int(SLOT_GAP))
	grid.add_theme_constant_override("v_separation", int(SLOT_GAP))
	scroll.add_child(grid)
	var slots := maxi(GRID_COLUMNS * GRID_ROWS, ceili(listed.size() / float(GRID_COLUMNS)) * GRID_COLUMNS)
	for i in slots:
		if i < listed.size():
			grid.add_child(_slot(m, listed[i], i % GRID_COLUMNS))
		else:
			var empty := Panel.new()
			empty.name = "empty_slot_%d" % i
			empty.custom_minimum_size = Vector2(SLOT, SLOT)
			empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			empty.add_theme_stylebox_override("panel", Kit.box(Color(0.55, 0.4, 0.22, 0.07), Color(0.48, 0.33, 0.17, 0.3), 2, 10))
			grid.add_child(empty)
	var panel := PanelContainer.new()
	panel.name = "item_detail"
	var style := Kit.box(Color(1, 0.96, 0.84, 0.5), Color(0.48, 0.33, 0.17, 0.45), 2, 12)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var detail_x := 24.0 + grid_w + 26.0
	Kit.place(panel, Rect2(detail_x, 24, 664 - detail_x - 18, m.CONTENT_BOTTOM - 24))
	m._right.add_child(panel)
	show_item(m)


## Fills the detail column with the chosen item, and marks its slot gold. Called when the page is built and whenever another
## item is chosen (the grid is left as it is).
static func show_item(m) -> void:
	var panel: PanelContainer = m._right.find_child("item_detail", true, false)
	if panel == null:
		return
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	var grid: Node = m._right.find_child("item_grid", true, false)
	if grid != null:
		for slot in grid.get_children():
			if slot is Button:
				Kit.set_selected(slot, str(slot.name) == "item_" + str(m.selected_item))
	var stack := VBoxContainer.new()
	stack.name = "detail_box"
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)
	var inner := ScrollContainer.new()
	inner.name = "detail_scroll"
	inner.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(inner)
	Kit.style_scroll(inner)
	var detail := vcol(inner, 8)
	var listed := listed_items(m)
	var ids := listed.map(func(entry): return entry.id)
	if listed.is_empty() or not ids.has(m.selected_item):
		m._empty(detail, "Nothing of this kind yet." if m.tab != "all" else "You are carrying nothing.")
		return
	var entry: Dictionary = listed[ids.find(m.selected_item)]
	var item := UiData.item(str(entry.id))
	var has_words := str(entry.description) != ""
	var big := icon(str(entry.icon), 120 if has_words else 168)
	big.name = "item_picture"
	big.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	detail.add_child(big)
	centred(m._words(detail, str(entry.name), 30, Kit.INK, true)).name = "item_name"
	var tag := ""
	for category in InventoryScreen.CATEGORIES:
		if category.id == entry.category:
			tag = str(category.tag)
	if tag != "":
		centred(italic(m, detail, tag, Kit.INK_HEADING))
	if int(entry.count) > 1:
		centred(italic(m, detail, "You have %d." % int(entry.count))).name = "item_count"
	if has_words:
		centred(m._words(detail, str(entry.description), 26, Kit.INK_SOFT)).name = "item_description"
	# The buttons sit under the words, outside the scroll, so they are always whole and in view.
	var actions := VBoxContainer.new()
	actions.name = "detail_actions"
	actions.add_theme_constant_override("separation", 8)
	stack.add_child(actions)
	if item.has("contents") and not SaveSystem.state.opened_items.get(entry.id, false):
		var open: Button = m._action(actions, "Open", m._open_item.bind(str(entry.id)))
		open.name = "open_button"
		open.custom_minimum_size = Vector2(170, 56)
	if item.has("view"):
		var read: Button = m._action(actions, view_word(entry), m._read_item.bind(str(entry.id)))
		read.name = "read_button"
		read.custom_minimum_size = Vector2(170, 56)
	actions.visible = actions.get_child_count() > 0


## What the button that shows an item says: Read for a document (a letter, a journal), View for a photo or an object.
static func view_word(entry: Dictionary) -> String:
	return "Read" if str(entry.get("category", "")) == "documents" else "View"


## One slot of the grid: a square button with the item's icon, gold-edged when chosen, and its count in a small badge. Clicking
## it, or the keyboard moving onto it, chooses it.
static func _slot(m, entry: Dictionary, column_index: int) -> Button:
	var slot := Kit.button("", "slot", 26)
	slot.name = "item_" + str(entry.id)
	slot.custom_minimum_size = Vector2(SLOT, SLOT)
	slot.tooltip_text = str(entry.name)
	slot.set_meta("column", column_index)
	Kit.set_selected(slot, entry.id == m.selected_item)
	slot.pressed.connect(m.select_item.bind(str(entry.id)))
	slot.focus_entered.connect(m.select_item.bind(str(entry.id)))
	var art := UiKit.picture(Kit.texture(str(entry.icon)))
	Kit.place(art, Rect2(12, 10, SLOT - 24, SLOT - 24))
	slot.add_child(art)
	if int(entry.count) > 1:
		var badge := Panel.new()
		badge.name = "count_badge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", Kit.box(Color(0.2, 0.12, 0.06, 0.92), Kit.GOLD_EDGE, 2, 8))
		Kit.place(badge, Rect2(SLOT - 46, SLOT - 38, 40, 32))
		var count := UiKit.label(26, Kit.CREAM)
		count.add_theme_font_override("font", UiKit.bold_font())
		count.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		count.text = str(int(entry.count))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(UiKit.fill(count))
		slot.add_child(badge)
	return slot


## The Inventory's own keys, after the menu has wired the page: Right from the grid's last column goes to the detail's button
## (or stays put when there is none), and Left from the detail's buttons comes back to the chosen slot.
static func wire_inventory(m) -> void:
	var grid: Node = m._right.find_child("item_grid", true, false)
	if grid == null:
		return
	var actions: Node = m._right.find_child("detail_actions", true, false)
	var first_action: Control = null
	if actions != null:
		for child in actions.get_children():
			if child is Button and not (child as Button).disabled:
				first_action = child
				break
	var chosen: Control = grid.find_child("item_" + str(m.selected_item), false, false)
	for slot in grid.get_children():
		if slot is Button and int(slot.get_meta("column", 0)) == GRID_COLUMNS - 1:
			slot.focus_neighbor_right = slot.get_path_to(first_action if first_action != null else slot)
	if actions != null and chosen != null:
		for child in actions.get_children():
			if child is Button:
				child.focus_neighbor_left = child.get_path_to(chosen)
