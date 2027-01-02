class_name MainHUD
extends CanvasLayer
## The HUD for exploring: the place and the objective at the top left, the mini map (and, when shown, the four navigation buttons) at the top right,
## the quick slots at the bottom left, and the prompt and notices at the bottom centre. It also owns the inventory screen
## and the viewer that shows a letter or a photo. It listens to HudEvents, so gameplay never calls it directly. Its corners
## hide on the title screen. Autoloaded as Hud.

const TITLE_SCENE := "res://scenes/StartScreen.tscn"
const WORLD_MAP_SCENE := "res://scenes/WorldMap.tscn"
const MARGIN := 14
## Whether the top-right buttons and the bottom-left quick slots are shown. Off: the Esc menu replaces the buttons.
const SHOW_CORNER_BUTTONS := false
## Whether the place name and the Current Objective text (top left) are shown. Off: the Esc menu shows the objective.
const SHOW_PLACE_AND_OBJECTIVE := false

var location: LocationPanel
var objective_panel: ObjectivePanel
var navigation: NavigationBar
var quick_slots: QuickItemSlots
var _talk_open := false
var prompt: InteractionPrompt
var notifications: NotificationSystem
var inventory: InventoryScreen
var journal: Control
var viewer: ItemViewer
## The evidence photo the viewer is showing, "" when it shows none.
var _photo_id := ""
var floor_map: FloorMap
var mini_map: MiniMap
var puzzle_screen: Control
## The pause and navigation menu (pause_menu.gd), on its own layer that keeps running while the game is paused.
var pause_menu: Control
var _pause_layer: CanvasLayer
var _corners: Control


func _ready() -> void:
	layer = 5
	_corners = Control.new()
	_corners.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(UiKit.fill(_corners))
	location = LocationPanel.new()
	objective_panel = ObjectivePanel.new()
	navigation = NavigationBar.new()
	quick_slots = QuickItemSlots.new()
	prompt = InteractionPrompt.new()
	notifications = NotificationSystem.new()

	var top_left := VBoxContainer.new()
	top_left.add_theme_constant_override("separation", 14)
	_add_region(_corners, top_left)
	top_left.add_child(_shrink_start(location))
	top_left.add_child(_shrink_start(objective_panel))
	location.expand_toggled.connect(objective_panel.set_expanded)

	var top_right := HBoxContainer.new()
	top_right.alignment = BoxContainer.ALIGNMENT_END
	_add_region(_corners, top_right)
	navigation.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_right.add_child(navigation)

	var bottom_left := VBoxContainer.new()
	bottom_left.alignment = BoxContainer.ALIGNMENT_END
	_add_region(_corners, bottom_left)
	bottom_left.add_child(_shrink_start(quick_slots))

	# The corner buttons and the quick slots stay built (tests and their signals use them) but are not shown while exploring:
	# the Esc menu holds Journal, Inventory, Map and Settings, and J and I still open the journal and the inventory.
	top_right.visible = SHOW_CORNER_BUTTONS
	bottom_left.visible = SHOW_CORNER_BUTTONS
	# The place name and the Current Objective text are hidden too; the Esc menu's first page shows the objective.
	top_left.visible = SHOW_PLACE_AND_OBJECTIVE

	# The mini map has the top right corner to itself.
	var map_corner := HBoxContainer.new()
	map_corner.alignment = BoxContainer.ALIGNMENT_END
	_add_region(_corners, map_corner)
	mini_map = MiniMap.new()
	mini_map.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	map_corner.add_child(mini_map)

	var bottom_centre := VBoxContainer.new()
	bottom_centre.alignment = BoxContainer.ALIGNMENT_END
	bottom_centre.add_theme_constant_override("separation", 8)
	_add_region(_corners, bottom_centre)
	notifications.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom_centre.add_child(notifications)
	prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom_centre.add_child(prompt)

	add_child(load("res://scripts/ui/chapter_card.gd").new()) # the title of each chapter as it begins

	# The inventory and the item viewer sit above the corners, and stay usable on the title screen.
	var screens := CanvasLayer.new()
	screens.layer = 21
	add_child(screens)
	inventory = InventoryScreen.new()
	screens.add_child(inventory)
	journal = load("res://scripts/ui/journal_screen.gd").new()
	screens.add_child(journal)
	viewer = ItemViewer.new()
	screens.add_child(viewer)
	floor_map = FloorMap.new()
	screens.add_child(floor_map)
	puzzle_screen = load("res://scripts/ui/symbol_puzzle.gd").new()
	screens.add_child(puzzle_screen)
	# The pause menu has a layer of its own, above the screens, that runs while the tree is paused.
	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 22
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)
	pause_menu = load("res://scripts/ui/pause_menu.gd").new()
	_pause_layer.add_child(pause_menu)

	HudEvents.location_changed.connect(_on_location_changed)
	HudEvents.objective_changed.connect(objective_panel.show_objective)
	HudEvents.objective_cleared.connect(objective_panel.hide_objective)
	HudEvents.interaction_changed.connect(_on_interaction_changed)
	HudEvents.inventory_changed.connect(quick_slots.refresh)
	HudEvents.notification_requested.connect(notifications.show_text)
	HudEvents.screen_requested.connect(_on_screen_requested)
	HudEvents.item_open_requested.connect(_open_item)
	HudEvents.item_view_requested.connect(_view_item)
	HudEvents.photo_view_requested.connect(_view_photo)
	HudEvents.puzzle_requested.connect(puzzle_screen.show_puzzle)
	viewer.point_examined.connect(_on_photo_point)
	HudEvents.dialogue_changed.connect(_on_dialogue_changed)
	HudEvents.places_changed.connect(objective_panel.show_places)
	quick_slots.slot_activated.connect(_on_slot_activated)
	quick_slots.refresh()


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	# The HUD steps aside while a conversation is on the full-screen stage.
	_corners.visible = scene != null and scene.scene_file_path != TITLE_SCENE and not HudEvents.dialogue_stage
	mini_map.talk_open = _talk_open
	mini_map.follow(scene, delta)
	# The quick slots leave the screen on the world map, and while a talk box is up.
	quick_slots.visible = not _talk_open and (scene == null or scene.scene_file_path != WORLD_MAP_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	# Esc opens the pause menu when the game is free. A screen that is open has already closed on this Esc and handled it (they sit
	# lower in the tree, so they see it first), so it never reaches here; the checks cover the rest. While the menu is open the
	# tree is paused, so this is not called, and the menu handles Esc itself.
	# A right click does the same.
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		if _can_pause():
			get_viewport().set_input_as_handled()
			pause_menu.open()
		return
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_I, KEY_J]):
		return
	# Same rules for both hotkeys: nothing opens over a dialogue, a scripted scene or another screen. The journal closes
	# itself on J (journal_screen.gd), so an open journal never reaches here.
	if _corners.visible and not inventory.visible and not journal.visible and not viewer.visible and not HudEvents.screen_open:
		get_viewport().set_input_as_handled()
		if event.keycode == KEY_I:
			inventory.show_inventory()
		else:
			journal.show_journal()


## The pause menu opens only over free play: not on the title screen, not over a dialogue, another screen, or a scripted scene.
func _can_pause() -> bool:
	if not _corners.visible or HudEvents.screen_open or HudEvents.dialogue_stage or _talk_open or pause_menu.is_open:
		return false
	if inventory.visible or journal.visible or viewer.visible or floor_map.visible or puzzle_screen.visible or _photo_id != "":
		return false
	var scene := get_tree().current_scene
	if scene != null:
		if scene.get("scripted") == true or scene.get("transitioning") == true:
			return false
		var talk = scene.get("scene_dialogue")
		if talk != null and talk.is_open:
			return false
	return true


## Puts a container over the whole screen, inset by the margin, so its contents sit in one corner.
func _add_region(root: Control, content: Container) -> void:
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, MARGIN)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(UiKit.fill(content))
	root.add_child(UiKit.fill(margin))


func _shrink_start(node: Control) -> Control:
	node.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return node


func _on_location_changed(location_name: String, chapter_name: String) -> void:
	location.location_name = location_name
	location.chapter_name = chapter_name
	location.location_icon = UiKit.texture(UiAssets.ICON_HOME)


func _on_interaction_changed(text: String) -> void:
	prompt.prompt_text = text


## The inventory opens for its own button, and for the popup's "View in Inventory". The map opens the building's plan indoors and the world map's
## page of the pause menu elsewhere; Settings opens that page of the pause menu.
func _on_screen_requested(screen_id: String) -> void:
	if screen_id == "inventory":
		if not inventory.visible:
			inventory.show_inventory()
	elif screen_id == "journal":
		_on_journal_requested()
	elif screen_id == "map":
		_on_map_requested()
	elif screen_id == "settings":
		_open_menu_page("settings")


## Opens the pause menu straight at one of its sections, when the game is free.
func _open_menu_page(section: String) -> void:
	if _can_pause() and pause_menu.open():
		pause_menu.select_screen(section)


## The Map button: closes the map if it is open. It opens the section map of the part of town the
## protagonist is in (SectionMap); on the world map itself, which is in no section, the pause menu opens at its map.
func _on_map_requested() -> void:
	if floor_map.visible:
		floor_map.close()
		return
	if HudEvents.screen_open:
		return
	var scene := get_tree().current_scene
	var scene_id: String = SectionMap.id_of(scene)
	var section := SectionMap.for_scene(scene_id)
	if section.is_empty():
		_open_menu_page("map")
		return
	floor_map.show_section(section)


func _on_slot_activated(_slot_index: int) -> void:
	notifications.show_text("Nothing to use here yet.")


## The quick slots leave the screen while a talk box is up, so they do not cover it.
func _on_dialogue_changed(is_open: bool) -> void:
	_talk_open = is_open


## Opening a box puts what is inside into the inventory, and takes the box out of it. The notice says what was added.
func _open_item(item_id: String) -> void:
	var names: Array = []
	for content_id in UiData.item(item_id).get("contents", []):
		SaveSystem.add_item(content_id)
		names.append(UiData.item(content_id).get("name", content_id))
	SaveSystem.state.inventory.erase(item_id)
	SaveSystem.state.opened_items[item_id] = true
	SaveSystem.save_game()
	if not names.is_empty():
		HudEvents.notification_requested.emit("Added to your inventory: " + ", ".join(PackedStringArray(names)))
	HudEvents.inventory_changed.emit()
	HudEvents.item_opened.emit(item_id)


## Reads a letter or a photo from the inventory: its views are shown one after another. The game takes no movement and
## no E while they are up.
func _view_item(item_id: String) -> void:
	HudEvents.screen_open = true
	for entry in UiData.item(item_id).get("view", []):
		viewer.show_item(entry)
		await viewer.closed
	HudEvents.screen_open = false


## Opens the photo viewer on a discovered evidence photo (data/evidence.json): the photo, its back, its zoom points and its
## text alternative. Looking at a zoom point examines it; closing the viewer examines the photo. A photo that is not
## discovered, or one that is already on show, is ignored. The input hold it found is kept, so it works over the journal.
func _view_photo(photo_id: String) -> void:
	var record: Dictionary = GameData.evidence.get(photo_id, {})
	if record.is_empty() or viewer.visible or _photo_id != "" or not SaveSystem.state.evidence.has(photo_id):
		return
	var item := record.duplicate()
	item["type"] = "photo"
	item["examined"] = SaveSystem.evidence_points(photo_id).duplicate()
	var was_open := HudEvents.screen_open
	HudEvents.screen_open = true
	_photo_id = photo_id
	viewer.show_item(item)
	await viewer.closed
	_photo_id = ""
	SaveSystem.examine_evidence(photo_id)
	HudEvents.screen_open = was_open
	if journal.visible:
		journal._focus_selected.call_deferred()


func _on_photo_point(point_id: String) -> void:
	if _photo_id != "":
		SaveSystem.examine_evidence(_photo_id, point_id)


## The Journal button: closes the journal if it is open, otherwise opens it unless another screen holds the game's input.
func _on_journal_requested() -> void:
	if journal.visible:
		journal.hide_journal()
	elif not HudEvents.screen_open and not viewer.visible:
		journal.show_journal()
