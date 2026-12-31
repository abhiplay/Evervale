extends SceneTree
## Checks: a click on the Lake opens it; its four blocks are joined by the path all the way round, both ways; every landmark can
## be reached and the water cannot; and the oak, the lamp and the pier's near posts are depth-sorted with Oliver.
## Run: Godot --headless --path . -s res://tests/lake_test.gd

## Per block: the exits as [walking direction, scene, spawn], places to reach, places that are closed.
const BLOCKS := {
	"Lake": {"exits": [[Vector2(-1, 0), "LakeNW", "from_nw"], [Vector2(0, 1), "LakeSE", "from_se"]],
		"open": [Vector2(455, 545), Vector2(1003, 565), Vector2(1100, 350)], "shut": [Vector2(300, 400), Vector2(568, 620), Vector2(1025, 640)]},
	"LakeNW": {"exits": [[Vector2(1, 0), "Lake", "from_ne"], [Vector2(0, 1), "LakeSW", "from_sw"]],
		"open": [Vector2(290, 555), Vector2(560, 300), Vector2(1100, 130)], "shut": [Vector2(1000, 600), Vector2(270, 470), Vector2(820, 300)]},
	"LakeSW": {"exits": [[Vector2(0, -1), "LakeNW", "from_nw"], [Vector2(1, 0), "LakeSE", "from_se"]],
		"open": [Vector2(735, 530), Vector2(760, 430), Vector2(400, 700)], "shut": [Vector2(900, 200), Vector2(735, 490), Vector2(980, 480)]},
	"LakeSE": {"exits": [[Vector2(0, -1), "Lake", "from_ne"], [Vector2(-1, 0), "LakeSW", "from_sw"]],
		"open": [Vector2(710, 575), Vector2(1195, 465), Vector2(300, 700), Vector2(850, 740)], "shut": [Vector2(400, 200), Vector2(1194, 418), Vector2(720, 680)]},
}

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(scene: String, spawn: String):
	save.state.pending_spawn = spawn
	var block = load("res://scenes/%s.tscn" % scene).instantiate()
	root.add_child(block)
	for i in 3:
		await process_frame
	block.set_physics_process(false)
	await physics_frame
	return block


func _close(block) -> void:
	root.remove_child(block)
	block.free()


## Talks to whoever is near and dismisses every line: [speaker, has a portrait, words] for each.
func _talk(block) -> Array:
	var said := []
	block._update_nearby()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	block._unhandled_input(press)
	var quiet := 0
	while quiet < 5:
		if block.scene_dialogue.is_open:
			quiet = 0
			said.append([block.scene_dialogue._speaker_label.text, block.scene_dialogue.stage.figure.visible, block.scene_dialogue._text_label.text])
			block.scene_dialogue.advance()
		else:
			quiet += 1
		await process_frame
	return said


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_lake.json"
	save.state = save.new_game_state()
	save.state.completed_missions = ["M01", "M02", "M03"]
	var map = load("res://scenes/WorldMap.tscn").instantiate()
	root.add_child(map)
	current_scene = map
	for i in 3:
		await process_frame
	check(map.enter_place(map.zone_by_id("lake")) == "went" and save.state.current_location == "lake", "entering the Lake opens it")
	current_scene = null
	_close(map)

	for id in BLOCKS:
		print(id)
		var facts: Dictionary = BLOCKS[id]
		var block = await _open(id, "from_map" if id == "Lake" else facts.exits[0][2])
		check(save.state.current_location == "lake", "it is the Lake on the map")
		for spot in facts.open:
			var goals: Array[Vector2] = [spot]
			check(block.click_walker.fits(spot) and not block.click_walker.route(block.player.position, goals).is_empty(), "%s can be walked to" % spot)
		for spot in facts.shut:
			check(not block.click_walker.fits(spot), "%s is closed" % spot)
		check(block.EXITS.filter(func(e): return e.scene.get_file().begins_with("Lake")).size() == facts.exits.size(), "it has %d ways to other blocks" % facts.exits.size())
		var start: Vector2 = block.player.position
		_close(block)
		for exit in facts.exits:
			# He arrives by this way, stays, can walk to it from the block's first way in, and walking out leads to the block next door.
			block = await _open(id, exit[2])
			block._physics_process(0.0)
			check(block.player.position.is_equal_approx(block.SPAWNS[exit[2]]) and not block.transitioning, "%s: he arrives and stays" % exit[2])
			var goals: Array[Vector2] = [start]
			check(start == block.player.position or not block.click_walker.route(block.player.position, goals).is_empty(), "%s: joined to the rest of the block" % exit[2])
			for i in 60:
				if block.transitioning:
					break
				block.move_player(exit[0], 0.0)
				block._physics_process(0.0)
				await process_frame
			var next: Array = block.EXITS.filter(func(e): return e.scene == "res://scenes/%s.tscn" % exit[1])
			check(block.transitioning and next.size() == 1 and save.state.pending_spawn == next[0].spawn, "%s: walking out goes to %s" % [exit[2], exit[1]])
			var arrive: String = save.state.pending_spawn
			_close(block)
			var other = await _open(exit[1], arrive)
			check(other.SPAWNS.has(arrive) and other.player.position == other.SPAWNS[arrive], "and arrives there at %s" % arrive)
			_close(other)

	print("The way back to the map, and what covers him")
	var lake = await _open("Lake", "from_map")
	for part in [["Lamp", 542.0], ["Post647", 592.0]]:
		var node: Node2D = lake.find_child(part[0], true, false)
		check(node != null and node.get_parent() == lake.player.get_parent() and is_equal_approx(node.position.y, part[1]), "%s is depth-sorted with Oliver" % part[0])
	for i in 60:
		lake.move_player(Vector2(1, 0), 0.0)
		await process_frame
	lake._physics_process(0.0)
	check(lake.transitioning and save.state.pending_spawn == "", "walking east out of the gate goes back to the map")
	_close(lake)
	var north_west = await _open("LakeNW", "from_ne")
	var oak: Node2D = north_west.find_child("Oak", true, false)
	check(oak != null and oak.get_parent() == north_west.player.get_parent() and oak.position.y > 500.0, "the oak is depth-sorted with Oliver")
	_close(north_west)
	print("The fisherman on the bench")
	var cove = await _open("LakeSW", "from_nw")
	cove.player.position = Vector2(735, 530)
	var walter: Node2D = cove.find_child("Person_walter_brooks", true, false)
	check(walter != null and walter.get_parent() == cove.player.get_parent() and walter.position.y < 530.0 and walter.position.y > 430.0, "Walter sits on the bench, depth-sorted with Oliver")
	check(walter.sprite.is_playing() and walter.sprite.sprite_frames.get_frame_count("fishing") == walter.LOOP.size(), "his fishing loop plays")
	var seen := {}
	var deadline := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < deadline and seen.size() < 3:
		seen[walter.sprite.frame] = true
		await process_frame
	check(seen.size() >= 3, "and moves on through its frames")
	check(walter.position.y + walter.float_at.y < 390.0 and not cove.click_walker.fits(walter.position + walter.float_at), "his float lies on the water, not the sand")
	var click: Dictionary = cove.click_target(walter.position + Vector2(0, -30))
	var beside: Array[Vector2] = [Vector2(735, 530)]
	check(click.interact and not cove.click_walker.route(cove.SPAWNS.from_nw, beside).is_empty(), "a click on him goes to talk")
	cove._update_nearby()
	check(cove.nearby.get("id", "") == "walter_brooks", "standing by him offers to talk")
	var first: Array = await _talk(cove)
	check(first.size() == 6 and first[0][0] == "Walter" and first[1][0] == "Oliver" and first.all(func(s): return s[1]), "the first talk goes back and forth, with a portrait each time")
	check(save.state.world_state.get("walter_met", false) == true and save.state.world_state.get("talked_to", []).has("walter_brooks"), "he counts as met")
	check(not cove.scripted, "Oliver can walk again")
	save.state.world_state["side_begun"] = ["S07"] # he has asked his favour already (fishing_test.gd)
	cove.get_node("SideQuests").refresh()
	var again: Array = await _talk(cove)
	var third: Array = await _talk(cove)
	check(again.size() == 1 and third.size() == 1 and again[0][2] != third[0][2], "later he has a few words, not the same twice running")
	for emotion in ["neutral", "smile", "thinking", "talk_02"]:
		check(ResourceLoader.exists("res://assets/portraits/walter/%s.png" % emotion), "his %s portrait is there" % emotion)
	_close(cove)
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
