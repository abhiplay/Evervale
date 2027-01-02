extends SceneTree
## Checks the woodland part of A Garden of Our Own (EV-MQ-002) and Something in the Mud (EV-EVT-010): the Community Garden
## opens from the map and goes back to it, the shed is locked before Henry and gives the can once after, Henry's tip sets
## its flag once, the forest flowers can be picked only in the right window and stay picked, and the mud event fires once,
## only after the quest, adds each clue once, gives a hint after 90 seconds and comes back as it was. Run:
## Godot --headless --path . -s res://tests/community_garden_test.gd

var failures: Array[String] = []
var save
var notes: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _new_state(completed: Array = [], world: Dictionary = {}) -> void:
	save.state = save.new_game_state()
	save.state.completed_missions = completed.duplicate()
	for key in world:
		save.state.world_state[key] = world[key]
	save.state.world_state["opening_stage"] = "done"
	notes.clear()


func _open(path: String, spawn: String = "from_map"):
	save.state.pending_spawn = spawn
	var scene = load(path).instantiate()
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _close(scene) -> void:
	if scene.scene_dialogue.is_open:
		scene.scene_dialogue.advance()
	scene.get_parent().remove_child(scene)
	scene.free()


## Closes any open line and lets frames pass until the condition holds (or the frames run out).
func _pump(scene, until: Callable, frames: int = 40) -> bool:
	for i in frames:
		if scene.scene_dialogue.is_open:
			scene.scene_dialogue.advance()
		await process_frame
		if until.call():
			return true
	return false


func _settle(scene) -> void:
	await _pump(scene, func(): return false, 6)


func _child(scene, file: String):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scripts/" + file:
			return child
	return null


func _shed_label(scene) -> String:
	for item in scene.interactables:
		if item.id == "shed":
			return item.label
	return ""


func _glints(scene) -> int:
	var count := 0
	for child in scene.get_children():
		if child.name.begins_with("Glint_"):
			count += 1
	return count


func _item_ids(scene) -> Array:
	var ids: Array = []
	for item in scene.interactables:
		ids.append(item.id)
	return ids


## Solid rectangles from a collision file, each grown by the width of the feet, to check by flood fill which ground is reached
## from a spawn (an approximation of the real physics, on an 8 pixel grid).
func _reachable(data_path: String, start: Vector2, size: Vector2) -> Callable:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	var rects: Array = []
	for solid in parsed.solids:
		var r = solid.rect
		rects.append(Rect2(r[0], r[1], r[2], r[3]).grow(7.0))
	var cell := 8
	var w := int(size.x) / cell + 1
	var h := int(size.y) / cell + 1
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array = [Vector2i(int(start.x) / cell, int(start.y) / cell)]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h or seen[c.y * w + c.x] == 1:
			continue
		var p := Vector2(c.x * cell + 4, c.y * cell + 4)
		var solid := false
		for r in rects:
			if r.has_point(p):
				solid = true
				break
		if solid:
			continue
		seen[c.y * w + c.x] = 1
		stack.append_array([c + Vector2i(1, 0), c + Vector2i(-1, 0), c + Vector2i(0, 1), c + Vector2i(0, -1)])
	# The distance from a point to the nearest ground reached.
	return func(point: Vector2) -> float:
		var best := 99999.0
		for y in h:
			for x in w:
				if seen[y * w + x] == 1:
					best = minf(best, point.distance_to(Vector2(x * cell + 4, y * cell + 4)))
		return best


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	var hud = root.get_node("/root/HudEvents")
	hud.notification_requested.connect(func(text: String): notes.append(text))

	print("The scene from the map")
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	_new_state()
	root.add_child(map)
	for i in 3:
		await process_frame
	var zone: Dictionary = {}
	for z in map.zones:
		if z.id == "greenhouse":
			zone = z
	check(not zone.is_empty() and zone.scene == "res://scenes/CommunityGarden.tscn", "the Community Garden place on the map opens scenes/CommunityGarden.tscn")
	map.get_parent().remove_child(map)
	map.free()

	print("Spawn and gate round trip")
	_new_state()
	var garden = await _open("res://scenes/CommunityGarden.tscn")
	check(garden.SCENE_ID == "community_garden" and garden.MAP_PLACE == "greenhouse", "scene id and map place are set")
	check(garden.player.position.is_equal_approx(garden.SPAWN_FROM_MAP), "arriving from the map appears above the gate")
	check(not garden.GATE_RECT.has_point(garden.player.position) and garden.player.position.y < garden.GATE_RECT.position.y - 40, "the spawn is well above the gate")
	check(save.state.current_location == "greenhouse", "the saved place is the Community Garden")
	check(garden.get_children().any(func(n): return n is StaticBody2D), "the garden has solid collisions (the shed among them)")
	check(garden.find_child("Shed", true, false) == null, "no code-drawn shed")
	check(garden.PICTURE_PATH.ends_with("garden/community_garden.webp") and garden.get_children().any(func(n): return n is Sprite2D and n.texture != null and n.texture.resource_path == garden.PICTURE_PATH), "the painted garden backdrop is the ground")
	var shed_open = garden.find_child("ShedOpen", true, false)
	check(shed_open != null and shed_open.texture.resource_path.ends_with("garden/shed_front_open.png") and not shed_open.visible and garden.find_child("ShedClosed", true, false).visible, "the closed shed stands there, and the open one is hidden until it is opened")
	for i in 60:
		garden.move_player(Vector2(0, -1), 0.0)
		await physics_frame
	check(garden.player.position.y < garden.SPAWN_FROM_MAP.y - 40 and not garden.transitioning, "the path goes up from the gate without leaving")
	garden.player.position = garden.GATE_RECT.get_center()
	garden._physics_process(0.0)
	check(garden.transitioning, "walking into the gate starts the move to the world map")
	check(save.state.pending_spawn == "", "the map is entered with no spawn id")
	_close(garden)

	print("The shed, before and after Henry")
	_new_state()
	garden = await _open("res://scenes/CommunityGarden.tscn")
	check(_item_ids(garden).has("shed"), "the shed can be used")
	garden._update_nearby()
	check(_shed_label(garden) == "Look at the shed", "before Henry the prompt is Look at the shed")
	garden._do_action("shed")
	check(await _pump(garden, func(): return not garden._shed_busy), "Oliver answers at the locked shed")
	check(int(save.state.inventory.get("watering_can", 0)) == 0 and not save.state.world_state.has("shed_opened"), "the shed stays shut before Henry's tip")
	save.state.world_state["henry_shed_told"] = true
	save.state.world_state["garden_quest_given"] = true
	save.state.world_state["mud_started"] = true
	garden._update_nearby()
	check(_shed_label(garden) == "Look at the shed", "after Henry but with the clues unfound the prompt is still Look at the shed")
	garden._do_action("shed")
	check(garden.scene_dialogue.is_open, "after Henry's tip but before the mud event Oliver says a line at the shed")
	await _pump(garden, func(): return not garden._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 0 and not save.state.world_state.has("shed_opened"), "the shed stays locked until the mud event is done")
	save.state.world_state["mud_event_done"] = true
	garden._update_nearby()
	check(_shed_label(garden) == "Open the shed", "once openable the prompt is Open the shed")
	garden._do_action("shed")
	await _pump(garden, func(): return not garden._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 1 and save.state.world_state.get("shed_opened", false) == true, "after the mud event the shed gives the watering can and sets shed_opened")
	garden._update_nearby()
	check(_shed_label(garden) == "Shed (empty)", "after opening the prompt is Shed (empty)")
	check(notes.any(func(n): return n.contains("watering can")), "opening the shed gives a notification")
	check(garden.find_child("ShedOpen", true, false).visible and not garden.find_child("ShedClosed", true, false).visible, "the open shed picture shows once the shed is opened")
	garden._do_action("shed")
	await _pump(garden, func(): return not garden._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 1, "the can is not given twice")
	_close(garden)
	garden = await _open("res://scenes/CommunityGarden.tscn")
	garden._do_action("shed")
	await _pump(garden, func(): return not garden._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 1, "after re-entering, the can is still not given twice")
	save.state.inventory.erase("watering_can")
	garden._do_action("shed")
	await _pump(garden, func(): return not garden._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 0, "a can used up later is not given again (shed_opened stays)")
	_close(garden)

	print("Henry's tip in the Town Square")
	_new_state(["M01", "M02", "M03"])
	var town = await _open("res://scenes/TownSquare.tscn")
	check(town.find_child("Person_henry_collins", true, false) == null, "before the garden quest Henry is in his café, not the square")
	_close(town)
	save.state.world_state["garden_quest_given"] = true
	town = await _open("res://scenes/TownSquare.tscn")
	check(town.find_child("Person_henry_collins", true, false) != null, "once the quest is given Henry is in the square")
	# The Town Square adds the pin node itself (one line in town_square.gd); the test relies on that.
	check(town.get_children().any(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("henry_shed_pin.gd")), "the Town Square carries Henry's map-pin node")
	var henry: Dictionary = {}
	for item in town.interactables:
		if item.id == "henry_collins":
			henry = item
	check(not henry.is_empty() and henry.get("flag", "") == "henry_shed_told" and not henry.lines.is_empty(), "Henry has the quest conversation with the henry_shed_told flag")
	check(not save.state.world_state.get("henry_shed_told", false), "the flag is not set before talking")
	town.player.position = henry.pos + Vector2(0, 30)
	town._update_nearby()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	town._unhandled_input(press)
	await process_frame
	await process_frame
	check(save.state.world_state.get("henry_shed_told", false) == true, "talking to Henry sets henry_shed_told")
	check(notes.count("Map pin added: Community Garden") == 0, "the map pin notice waits until Henry has finished talking")
	await _pump(town, func(): return not town.scene_dialogue.is_open)
	await _pump(town, func(): return notes.has("Map pin added: Community Garden"), 30)
	check(notes.count("Map pin added: Community Garden") == 1, "once he has finished, talking gives the notification 'Map pin added: Community Garden'")
	town._unhandled_input(press)
	await process_frame
	await process_frame
	await _pump(town, func(): return not town.scene_dialogue.is_open)
	check(notes.count("Map pin added: Community Garden") == 1, "talking again does not repeat the notification")
	_close(town)
	town = await _open("res://scenes/TownSquare.tscn")
	check(town.find_child("Person_henry_collins", true, false) == null, "after the tip Henry goes back to his café")
	_close(town)

	print("Forest flowers")
	_new_state(["M01", "M02", "M03"])
	var forest = await _open("res://scenes/Forest.tscn")
	var flowers = _child(forest, "forest_flowers.gd")
	check(flowers != null, "the forest has the flower patches node")
	check(_glints(forest) == 0 and not forest.interactables.any(func(i): return i.get("flower", false)), "before Henry's tip there are no patches")
	_close(forest)
	save.state.world_state["garden_quest_given"] = true
	forest = await _open("res://scenes/Forest.tscn")
	check(_glints(forest) == 0, "after the quest is given but before Henry's tip there are still no patches")
	_close(forest)
	save.state.world_state["henry_shed_told"] = true
	forest = await _open("res://scenes/Forest.tscn")
	flowers = _child(forest, "forest_flowers.gd")
	check(_glints(forest) == 3 and forest.interactables.filter(func(i): return i.get("flower", false)).size() == 3, "after Henry's tip three patches glint and can be used")
	var reach: Callable = _reachable("res://data/forest_collision.json", forest.SPAWN_FROM_MAP, forest.IMAGE_SIZE)
	var all_reachable := true
	var clear := true
	for patch in flowers.PATCHES:
		all_reachable = all_reachable and reach.call(patch.pos) < forest.INTERACT_RADIUS - 15.0
		clear = clear and not forest.GATE_RECT.has_point(patch.pos)
	check(all_reachable, "every patch can be reached from the entrance (ground within reach of the interaction radius)")
	check(clear, "no patch is in the gate")
	# Pick one by pressing E beside it.
	var first: Dictionary = flowers.PATCHES[0]
	forest.player.position = first.pos
	forest._update_nearby()
	check(forest.nearby.get("id", "") == first.id, "standing at a patch offers its pick prompt")
	flowers._unhandled_input(press)
	check(int(save.state.inventory.get(first.id, 0)) == 1 and save.state.world_state.garden_flowers == [first.id], "E picks the flower into the inventory and world_state.garden_flowers")
	check(notes.any(func(n): return n.begins_with("Picked: ")), "picking gives a notification")
	check(not flowers.pick(first.id) and int(save.state.inventory.get(first.id, 0)) == 1, "the same patch can not be picked twice")
	await process_frame
	check(_glints(forest) == 2, "the picked patch loses its glint")
	_close(forest)
	forest = await _open("res://scenes/Forest.tscn")
	flowers = _child(forest, "forest_flowers.gd")
	check(_glints(forest) == 2 and not forest.interactables.any(func(i): return i.id == first.id), "re-entering keeps the picked patch gone")
	check(not save.state.world_state.get("garden_flowers_done", false), "two of three do not finish the step")
	flowers.pick(flowers.PATCHES[1].id)
	flowers.pick(flowers.PATCHES[2].id)
	check(save.state.world_state.get("garden_flowers_done", false) == true and save.state.world_state.garden_flowers.size() == 3, "the third kind sets garden_flowers_done")
	await process_frame
	check(_glints(forest) == 0, "no glints are left when all three are picked")
	_close(forest)
	forest = await _open("res://scenes/Forest.tscn")
	check(_glints(forest) == 0 and not forest.interactables.any(func(i): return i.get("flower", false)), "all three stay gone after re-entering")
	_close(forest)

	print("The mud event, before the quest")
	_new_state(["M01", "M02", "M03"])
	garden = await _open("res://scenes/CommunityGarden.tscn")
	var mud = _child(garden, "mud_event.gd")
	check(mud != null, "the garden has the mud event")
	garden.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	check(not save.state.world_state.get("mud_started", false) and not garden.scene_dialogue.is_open, "it does not fire before the quest has started")
	save.state.world_state["garden_quest_given"] = true
	mud._physics_process(0.0)
	check(not save.state.world_state.get("mud_started", false), "it does not fire before Henry's tip either")
	_close(garden)

	print("The mud event, first approach")
	_new_state(["M01", "M02", "M03"], {"garden_quest_given": true, "henry_shed_told": true})
	garden = await _open("res://scenes/CommunityGarden.tscn")
	mud = _child(garden, "mud_event.gd")
	check(_glints(garden) == 0, "no glints before the approach")
	garden.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	check(save.state.world_state.get("mud_started", false) == true and garden.scene_dialogue.is_open, "walking onto the verge fires it and Oliver speaks")
	check(not garden.scripted, "time is not frozen: the scene is not scripted")
	check(_glints(garden) == 3, "three things glint")
	for id in ["mud_footprints", "mud_fabric", "mud_tree"]:
		check(_item_ids(garden).has(id), "%s can be inspected" % id)
	garden._do_action("shed")
	check(not garden._shed_busy and garden.scene_dialogue.is_open, "a shed use while the event has just started adds no second dialogue")
	await _pump(garden, func(): return not mud._busy)
	garden._do_action("shed")
	await _pump(garden, func(): return not garden._shed_busy)
	check(int(save.state.inventory.get("watering_can", 0)) == 0 and not save.state.world_state.has("shed_opened"), "the shed does not open before all clues are seen")
	for thing in mud.THINGS:
		var click: Dictionary = garden.click_target(thing.glint)
		check(click.get("interact", false) == true and click.pos == thing.pos, "clicking the %s glint walks to it and inspects" % thing.id)
	# It never fires twice: out and in again, and a fresh visit.
	garden.player.position = Vector2(798, 700)
	mud._physics_process(0.0)
	garden.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	check(not garden.scene_dialogue.is_open, "walking onto the verge again does not fire it again")

	print("Art and reachability")
	for id in ["footprints", "fabric", "tree"]:
		var sprite = garden.find_child("MudSprite_" + id, true, false)
		check(sprite != null and sprite.texture != null and sprite.texture.resource_path.begins_with("res://assets/environments/garden/"), "the %s thing is drawn with its garden texture" % id)
	check(garden.find_child("MudSprite_footprints", true, false).z_index == -9, "the footprints lie on the ground, under everyone")
	var ground: Callable = _reachable("res://data/community_garden_collision.json", garden.SPAWN_FROM_MAP, garden.IMAGE_SIZE)
	check(ground.call(garden.SHED_USE) < 9.0, "the spot in front of the shed doors is reachable from the gate")
	check(not garden.GATE_RECT.has_point(garden.SPAWN_FROM_MAP) and ground.call(garden.GATE_RECT.get_center()) < 9.0, "the gate is reachable from the spawn")
	check(mud.ZONE.has_point(garden.SHED_USE) and ground.call(mud.ZONE.get_center()) < 9.0, "the mud verge before the shed is reachable")
	for thing in mud.THINGS:
		check(ground.call(thing.pos) < 9.0 and thing.pos.distance_to(thing.glint) < garden.INTERACT_RADIUS + 20.0, "the %s spot is reachable and close to its glint" % thing.id)
		check(not garden.GATE_RECT.has_point(thing.pos), "the %s spot is not in the gate" % thing.id)

	print("The three clues")
	var clues: Array = save.state.collected_clues
	mud.inspect("footprints")
	await _pump(garden, func(): return not mud._busy)
	check(clues.has("EV-CL-001") and clues.size() == 1 and save.state.world_state.mud_seen == ["footprints"], "the footprints add EV-CL-001 and are recorded")
	check(_glints(garden) == 2, "a seen thing loses its glint")
	mud.inspect("footprints")
	await _pump(garden, func(): return not mud._busy)
	check(clues.size() == 1 and save.state.world_state.mud_seen.size() == 1, "looking again repeats the line and does not duplicate the clue")
	check(not save.state.world_state.get("mud_event_done", false), "one of three is not the end")

	print("The optional scent spot")
	check(_item_ids(garden).has("mud_scent") and not mud.THINGS.any(func(t): return t.id == "scent"), "the scent is a fourth spot that is not one of the three required things")
	check(ground.call(mud.SCENT.pos) < 9.0 and not garden.GATE_RECT.has_point(mud.SCENT.pos), "the scent spot is reachable and not in the gate")
	check(mud.THINGS[0].line.contains("Human-sized") and mud.THINGS[0].line.contains("stop") and not mud.THINGS[0].line.contains("Small"), "the footprint line: human-sized prints that stop where no path is visible")
	check(mud.THINGS[1].line.contains("stitched, repeating trim"), "the fabric line mentions a stitched, repeating trim")
	check(mud.THINGS[2].line.contains("same marker as on the paper") and mud.THINGS[2].line.contains("repeat along a route"), "the tree line: the same marker, may repeat along a route")
	var coco_node = garden.get_node_or_null("CocoFollower")
	var coco_was = null
	if coco_node != null:
		coco_was = coco_node._enabled
		coco_node._enabled = false
	check(coco_node == null or not coco_node.present(), "Coco is not with Oliver in this check, so the scent is inspected without her")
	var idle_before: float = mud.idle
	garden._do_action("mud_scent")
	check(garden.scene_dialogue.is_open and save.state.world_state.get("mud_scent_seen", false) == true, "the scent is inspectable without Coco and sets mud_scent_seen")
	await _pump(garden, func(): return not mud._busy)
	check(clues.size() == 1 and save.state.world_state.mud_seen == ["footprints"] and not save.state.world_state.get("mud_event_done", false), "the scent adds no clue, no mud_seen entry and does not finish the event")
	check(_glints(garden) == 2 and absf(mud.idle - idle_before) < 0.5, "the scent changes neither the glints nor the hint timer")
	garden._do_action("mud_scent")
	await _pump(garden, func(): return not mud._busy)
	check(clues.size() == 1 and save.state.world_state.mud_seen.size() == 1, "looking at the scent again repeats the line and still changes nothing")
	if coco_node != null:
		coco_node._enabled = coco_was
		if coco_node.present():
			garden._do_action("mud_scent")
			check(garden.scene_dialogue._text_label.text.contains("scent"), "with Coco present the scent spot still works (her reaction follows)")
			await _pump(garden, func(): return not mud._busy)
	# State comes back on re-entry.
	_close(garden)
	garden = await _open("res://scenes/CommunityGarden.tscn")
	mud = _child(garden, "mud_event.gd")
	check(_glints(garden) == 2 and _item_ids(garden).has("mud_footprints") and _item_ids(garden).has("mud_tree"), "re-entering restores the glints for what is left, and all three interactions")
	garden.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	check(not garden.scene_dialogue.is_open, "the event does not fire again after re-entering")

	print("The hint after 90 seconds")
	mud.idle = 0.0
	mud._physics_process(30.0)
	check(not garden.scene_dialogue.is_open, "no hint after 30 seconds")
	mud._physics_process(30.0)
	mud._physics_process(29.0)
	check(not garden.scene_dialogue.is_open and mud.idle < 90.0, "no hint after 89 seconds")
	mud._physics_process(5.0)
	check(garden.scene_dialogue.is_open and mud._hint_given, "a hint line appears after 90 seconds without progress")
	check(mud._glints["tree"].scale.x > 1.2 and mud._glints["fabric"].scale.x == 1.0, "Oliver's hint is the carved branch and its glint grows brighter")
	await _pump(garden, func(): return not mud._busy)
	mud._physics_process(500.0)
	check(not garden.scene_dialogue.is_open, "the hint is given once until there is progress")
	mud.inspect("tree")
	await _pump(garden, func(): return not mud._busy)
	check(clues.has("EV-CL-003") and mud.idle < 1.0 and not mud._hint_given, "finding the tree adds EV-CL-003 and restarts the hint timer")
	mud.inspect("fabric")
	await _pump(garden, func(): return not mud._busy)
	check(clues.has("EV-CL-002") and clues.size() == 3, "the fabric adds EV-CL-002: three clues, each once")
	check(save.state.world_state.get("mud_event_done", false) == true and _glints(garden) == 0, "all three seen sets mud_event_done and ends the glints")
	mud._physics_process(500.0)
	check(not garden.scene_dialogue.is_open, "no hint once the event is done")
	mud.inspect("tree")
	await _pump(garden, func(): return not mud._busy)
	check(clues.size() == 3, "a clue can still be looked at again afterwards without duplicating")
	_close(garden)
	garden = await _open("res://scenes/CommunityGarden.tscn")
	mud = _child(garden, "mud_event.gd")
	garden.player.position = mud.ZONE.get_center()
	mud._physics_process(0.0)
	check(not garden.scene_dialogue.is_open and _glints(garden) == 0 and _item_ids(garden).has("mud_tree"), "after it is done: no new event, no glints, the clues can still be revisited")
	_close(garden)

	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
