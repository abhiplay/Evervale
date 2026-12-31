extends SceneTree
## The flowers, pots and beds on the lawn at home: Oliver walks round them, never over them, and can still get everywhere he needs.
##   godot --headless --path . -s res://tests/garden_solid_test.gd
const STEP := 10.0
var failures := 0
var save: Node


func check(ok: bool, message: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + message)
	failures += 0 if ok else 1


func _open(world: Dictionary):
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03", "EV-MQ-001"]
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done", "our_new_home_done": true, "garden_quest_given": true, "garden_plot_watered": true, "garden_flowers_done": true, "shed_opened": true, "mud_event_done": true}, true)
	save.state.world_state.merge(world, true)
	var scene = load("res://scenes/ExteriorHome.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 4:
		await physics_frame
	return scene


func _fits(scene, feet: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var shape: CollisionShape2D = scene.player.find_children("*", "CollisionShape2D", false, false)[0]
	query.shape = shape.shape
	query.transform = Transform2D(shape.rotation, feet + shape.position)
	query.exclude = [scene.player.get_rid()]
	return scene.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _quest(scene) -> Node:
	for child in scene.get_children():
		if child.get_script() == load("res://scripts/garden_quest.gd"):
			return child
	return null


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://garden_solid_test.json"
	print("The finished garden")
	var scene = await _open({"garden_sockets": ["1", "2", "3"], "garden_decorated": true})
	var quest = _quest(scene)
	var things := {"the bed": quest.PLOT_RECT}
	for node in quest._flower_nodes.values() + quest._border_nodes:
		if not String(node.name).contains("string_lights") and not String(node.name).contains("house_sign"):
			things[String(node.name)] = quest._foot(node)
	check(things.size() == 9, "the bed, three flowers and five pieces stand on the lawn (%d)" % things.size())
	for name in things:
		var area: Rect2 = things[name]
		check(not _fits(scene, area.get_center() + Vector2(0, 6)), "%s: nobody can stand on it" % name)
		# Pressing on against it for a second from each side, he never gets onto it.
		var over := false
		for way in [["move_down", Vector2(area.get_center().x, area.position.y - 8)], ["move_up", Vector2(area.get_center().x, area.end.y + 34)]]:
			if not _fits(scene, way[1]):
				continue
			scene.player.position = way[1]
			Input.action_press(way[0])
			for i in 25:
				await physics_frame
				over = over or area.grow(-3).has_point(scene.player.position - Vector2(0, 4))
			Input.action_release(way[0])
			await physics_frame
		check(not over, "%s: he does not walk over it" % name)
	print("Getting about")
	var reached := {}
	var queue := [Vector2i(75, 47)]
	reached[queue[0]] = true
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to: Vector2i = at + d
			if not reached.has(to) and Rect2i(0, 0, 163, 96).has_point(to) and _fits(scene, Vector2(to) * STEP):
				reached[to] = true
				queue.append(to)
	var spots := {"the gate": Vector2(750, 830), "in front of the bed": Vector2(530, 650), "Coco's corner": Vector2(600, 640), "beside the bluebells": Vector2(440, 540), "below the lavender": Vector2(450, 740), "beside the flower border": Vector2(1010, 480), "between the bed and the planter": Vector2(530, 550)}
	for spot in spots:
		var where: Vector2 = spots[spot]
		check(reached.has(Vector2i(where / STEP)), "%s can be walked to" % spot)
	scene.free()

	print("Planting")
	for socket in load("res://scripts/garden_quest.gd").SOCKETS:
		scene = await _open({})
		quest = _quest(scene)
		save.state.inventory["watering_can"] = 1
		save.state.inventory[socket.item] = 1
		scene.player.position = socket.pos
		await physics_frame
		check(_fits(scene, socket.pos), "%s: he can stand on the bare soil" % socket.name)
		quest.interact_socket(socket.id)
		for i in 60:
			await physics_frame
		var area: Rect2 = quest._foot(quest._flower_nodes[socket.id])
		check(scene.player.position.y > area.end.y and _fits(scene, scene.player.position), "%s: he steps back and stands free %s" % [socket.name, scene.player.position])
		check(not _fits(scene, socket.pos), "%s: then nobody can stand on them" % socket.name)
		scene.free()
	print("ALL CHECKS PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(1 if failures else 0)
