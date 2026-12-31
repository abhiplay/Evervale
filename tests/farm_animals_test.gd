extends SceneTree
## Checks the animals of the Farm (scripts/farm_animals.gd): the cow stands on clear ground, is solid, moves her head and tail and looks at Oliver when
## he comes near; the hens walk and peck, stay on open ground, run from Oliver and never block him; the things to look at can still be reached.
## Run: Godot --headless --path . -s res://tests/farm_animals_test.gd

var failures := 0


func check(passed: bool, what: String) -> void:
	print(("  ok    " if passed else "  FAIL  ") + what)
	if not passed:
		failures += 1


func _initialize() -> void:
	await process_frame
	var save = root.get_node("/root/SaveSystem")
	save.state = save.new_game_state()
	save.state.world_state.merge({"opening_stage": "done", "house_task": "done"}, true)
	save.state.pending_spawn = "from_map"
	var farm = load("res://scenes/Farm.tscn").instantiate()
	root.add_child(farm)
	current_scene = farm
	for i in 10:
		await physics_frame
	var animals = farm.get_node("FarmAnimals")
	check(animals.cow != null and animals.hens.size() == 6, "a cow and six hens")
	check(not farm.click_walker.fits(animals.COW) and not farm.click_walker.fits(animals.COW + Vector2(-40, 0)), "nobody walks through the cow")
	var start: Vector2 = farm.player.position
	for spot in [Vector2(722, 690), Vector2(722, 600), Vector2(840, 690), Vector2(530, 640), Vector2(1060, 660)]:
		var goals: Array[Vector2] = [spot]
		check(not farm.click_walker.route(start, goals).is_empty(), "there is a way to %s" % spot)
	for thing in farm.interactables:
		if thing.pos.x < -1000.0: # put away
			continue
		var reach := false
		for i in 24:
			var goals: Array[Vector2] = [thing.pos + Vector2.RIGHT.rotated(TAU * i / 24.0) * farm.INTERACT_RADIUS * 0.8]
			reach = reach or (farm.click_walker.fits(goals[0]) and not farm.click_walker.route(start, goals).is_empty())
		check(reach, "%s can be reached" % thing.id)

	# A minute and a half of farm life, played quickly.
	farm.player.position = Vector2(60, 472)
	var cow_pictures := {}
	var hen_pictures := {}
	var from: Array = animals.hens.map(func(h): return h.sprite.position)
	var farthest := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var off_ground := 0
	for i in 2700:
		animals._process(1.0 / 30.0)
		cow_pictures[animals.cow.frame] = true
		for h in 6:
			var sprite: Sprite2D = animals.hens[h].sprite
			hen_pictures[sprite.frame] = true
			farthest[h] = maxf(farthest[h], from[h].distance_to(sprite.position))
			if i % 15 == 0 and not farm.click_walker.fits(sprite.position):
				off_ground += 1
	check([0, 1, 2, 3, 6, 7].all(func(f): return cow_pictures.has(f)), "the cow chews, swings her tail and eats (%s)" % str(cow_pictures.keys()))
	check(not cow_pictures.has(4), "she looks at nobody while Oliver is far away")
	check(hen_pictures.size() == 6, "the hens stand, walk and peck")
	check(farthest.min() > 12.0, "every hen goes for a walk (%s)" % str(farthest.map(func(d): return roundi(d))))
	check(off_ground == 0, "they stay on open ground (%d)" % off_ground)

	farm.player.position = animals.COW + Vector2(0, 70)
	animals._process(0.02)
	check(animals.cow.frame == 4, "the cow looks at Oliver when he comes near")

	var hen: Dictionary = animals.hens[0]
	hen.sprite.position = Vector2(520, 640)
	hen.goal = Vector2.INF
	hen.running = false
	farm.player.position = Vector2(500, 640)
	for i in 45:
		animals._process(1.0 / 30.0)
	check(hen.sprite.position.distance_to(farm.player.position) > 60.0, "a hen runs from his feet (%d px)" % hen.sprite.position.distance_to(farm.player.position))
	farm.free()
	print("farm_animals_test: %s" % ("all passed" if failures == 0 else "%d FAILED" % failures))
	quit(0 if failures == 0 else 1)
