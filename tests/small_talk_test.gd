extends SceneTree
## Checks the background people: each can be walked up to and talked to, says another piece of small talk each time, and nobody can walk into a
## person: the player stops far enough away that the two pictures stand side by side.
## Run: Godot --headless --path . -s res://tests/small_talk_test.gd

const PLACES := {"Cafe": ["cafe_guest_1", "cafe_guest_2"], "Bookstore": ["bookshop_browser"], "Florist": ["florist_customer"],
	"LibraryMainHall": ["library_reader_1", "library_reader_2"], "TownSquare": ["townsman_business", "townswoman_shorts", "rose_west"]}

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _press() -> void:
	for down in [true, false]:
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://small_talk_test.json"
	for place in PLACES:
		print(place)
		save.state = save.new_game_state()
		save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true}, true)
		save.state.completed_missions = ["M01", "M02"]
		var scene = load("res://scenes/%s.tscn" % place).instantiate()
		root.add_child(scene)
		current_scene = scene
		scene.EXITS = [] # he stays in the scene, however he walks
		for i in 8:
			await physics_frame
		# Only the person: the lamp and the bench nearby have words of their own.
		for id in PLACES[place]:
			scene.interactables = scene.interactables.filter(func(i): return i.has("character") and i.id != "square_lamp")
			await _close_up(scene, id)
			if id != "rose_west":
				await _talks(scene, id)
		root.remove_child(scene)
		scene.free()
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _figure(scene: Node, id: String) -> Node2D:
	return scene.find_child("Person_" + id, true, false)


## Walks at the person from every side on which there is room, and measures how near he comes.
func _close_up(scene: Node, id: String) -> void:
	var person := _figure(scene, id)
	var tall: float = scene.PLAYER_SCALE * PlayerCharacter.HEIGHT
	var sides := 0
	var beside := 0
	var reach := tall * 0.75
	for turn in 8:
		var way := Vector2.from_angle(TAU * turn / 8.0)
		scene.player.position = person.position + way * reach
		await physics_frame
		if not scene.click_walker.fits(scene.player.position):
			continue
		sides += 1
		for i in 60:
			var to: Vector2 = person.position - scene.player.position
			if absf(way.x) > 0.9:
				to.y = 0.0 # straight at them from the side
			scene.move_player(to.normalized(), 0.0)
			await physics_frame
		var apart: Vector2 = (scene.player.position - person.position).abs() / tall
		if not (apart.x > 0.3 or apart.y > 0.16):
			check(false, "%s: from %.0f degrees he stops %.2f x %.2f of his height away" % [id, rad_to_deg(way.angle()), apart.x, apart.y])
		# Beside them, stopped by them and not by a table: near enough to talk.
		if absf(way.x) > 0.9 and apart.x < 0.65:
			beside += 1
			if scene.player.position.distance_to(person.position) >= scene.INTERACT_RADIUS:
				check(false, "%s: he can talk from beside them" % id)
	check(sides >= 2, "%s is not walked into (%d sides, %d beside them)" % [id, sides, beside])


func _talks(scene: Node, id: String) -> void:
	var person := _figure(scene, id)
	var item: Dictionary = scene.interactables.filter(func(i): return i.id == id)[0]
	var stand := Vector2.INF
	for reach in [0.3, 0.36, 0.4, 0.45]:
		for turn in 16:
			var spot: Vector2 = person.position + Vector2.from_angle(TAU * turn / 16.0) * reach * scene.PLAYER_SCALE * PlayerCharacter.HEIGHT
			if stand == Vector2.INF and spot.distance_to(person.position) < scene.INTERACT_RADIUS - 4.0 and scene.click_walker.fits(spot):
				stand = spot
	check(stand != Vector2.INF, "%s can be reached" % id)
	if stand == Vector2.INF:
		return
	scene.player.position = stand
	for i in 3:
		await physics_frame
	var said := {}
	var again := false
	var last: Array = []
	for i in 8:
		if scene.nearby.get("id", "") != id:
			check(false, "E talks to %s there (it is %s)" % [id, scene.nearby.get("id", "nobody")])
			return
		var words: Array = item.lines
		again = again or words == last
		last = words
		said[str(words)] = true
		await _press()
		if not scene.scene_dialogue.is_open:
			check(false, "%s answers" % id)
			return
		for n in 30:
			if scene.scene_dialogue.is_open:
				await _press()
				await process_frame
		for n in 3:
			await physics_frame
	check(said.size() >= 3 and not again, "%s says something else each time (%d pieces in 8 talks)" % [id, said.size()])
