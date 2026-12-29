extends SceneTree
## Checks the textures on the flowers and cottage garden props: Forest patch sprites (growing, then picked and not pickable
## again), the plot's dry / watered / sprout pictures, the planted flower pictures and the finale's border pieces
## (textures loaded, clear of the path corridor, overhead pieces above, others depth-sorted).
## Run: Godot --headless --path . -s res://tests/garden_props_art_test.gd

var failures: Array[String] = []
var save


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	var Flowers = load("res://scripts/forest_flowers.gd")
	var Garden = load("res://scripts/garden_quest.gd")

	print("Forest patches")
	_state({"henry_shed_told": true, "garden_quest_given": true})
	var forest = await _open("res://scenes/Forest.tscn")
	var flowers = _child(forest, "res://scripts/forest_flowers.gd")
	for patch in Flowers.PATCHES:
		var sprite: Sprite2D = flowers._sprites.get(patch.id)
		check(sprite != null and sprite.texture != null, "%s has a patch sprite" % patch.id)
		check(sprite != null and sprite.texture.resource_path.ends_with("flower_patch_%s.png" % patch.art), "%s shows the growing patch" % patch.id)
		check(sprite != null and sprite.position == patch.pos and sprite.get_parent() == forest._depth_root, "%s sits on its patch and is depth-sorted" % patch.id)
		check(flowers._glints.has(patch.id), "%s still glints" % patch.id)
	check(flowers.pick("wildflower_daisy"), "the daisies are picked")
	var daisy: Sprite2D = flowers._sprites["wildflower_daisy"]
	check(daisy.texture.resource_path.ends_with("flower_patch_daisy_picked.png"), "the picked patch shows the picked picture")
	check(not flowers._glints.has("wildflower_daisy"), "a picked patch no longer glints")
	check(not flowers.pick("wildflower_daisy"), "a picked patch cannot be picked again")
	check(flowers._sprites["wildflower_bluebell"].texture.resource_path.ends_with("flower_patch_bluebell.png"), "the others still grow")
	_close(forest)
	forest = await _open("res://scenes/Forest.tscn")
	flowers = _child(forest, "res://scripts/forest_flowers.gd")
	check(flowers._sprites["wildflower_daisy"].texture.resource_path.ends_with("_picked.png"), "the picked picture is restored on re-entry")
	_close(forest)
	_state({})
	forest = await _open("res://scenes/Forest.tscn")
	check(_child(forest, "res://scripts/forest_flowers.gd")._sprites.is_empty(), "no patch sprites before the quest reaches the Forest")
	_close(forest)

	print("Cottage plot and sockets")
	_state({"opening_stage": "done", "garden_plot_watered": false}, ["M01", "M02", "M03"])
	var home = await _open("res://scenes/ExteriorHome.tscn")
	var garden = _child(home, "res://scripts/garden_quest.gd")
	check(garden._plot_node != null and garden._plot_node.texture.resource_path.ends_with("plot_dry.png"), "the dry plot shows plot_dry")
	check(garden._plot_node.position == Garden.PLOT_RECT.get_center(), "the plot sprite is centred on the plot rectangle")
	save.state.world_state["garden_plot_watered"] = true
	await physics_frame
	await physics_frame
	check(garden._plot_node.texture.resource_path.ends_with("plot_watered.png"), "watering shows plot_watered first")
	await create_timer(Garden.SPROUT_DELAY + 0.4).timeout
	check(garden._plot_node.texture.resource_path.ends_with("plot_sprout.png"), "then the sprouts")
	_close(home)
	_state({"opening_stage": "done", "garden_plot_watered": true, "garden_quest_given": true, "garden_sockets": ["1", "2", "3"], "garden_decorated": true}, ["M01", "M02", "M03"])
	home = await _open("res://scenes/ExteriorHome.tscn")
	garden = _child(home, "res://scripts/garden_quest.gd")
	check(garden._plot_node.texture.resource_path.ends_with("plot_sprout.png"), "a watered plot is restored with sprouts")
	for socket in Garden.SOCKETS:
		var node: Sprite2D = garden._flower_nodes.get(socket.id)
		check(node != null and node.texture.resource_path.ends_with(socket.art + ".png"), "socket %s shows %s" % [socket.id, socket.art])
	print("Border pieces")
	var corridor := Rect2(640, 430, 180, 410)
	check(garden._border_nodes.size() == Garden.BORDER.size(), "every border piece is placed")
	for i in Garden.BORDER.size():
		var entry: Dictionary = Garden.BORDER[i]
		var node: Sprite2D = garden._border_nodes[i]
		check(node.texture != null and node.texture.resource_path.ends_with(entry.art + ".png"), "%s has its texture" % entry.art)
		if entry.get("overhead", false):
			check(node.z_index > 0 and node.get_parent() == home, "%s hangs overhead" % entry.art)
		else:
			var width: float = node.texture.get_width() * node.scale.x
			var box := Rect2(entry.pos.x - width / 2.0, entry.pos.y - node.texture.get_height() * node.scale.y, width, node.texture.get_height() * node.scale.y)
			check(not corridor.intersects(box), "%s is clear of the path corridor" % entry.art)
			check(node.get_parent() == home._depth_root, "%s is depth-sorted" % entry.art)
	_close(home)

	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _state(world: Dictionary, completed: Array = []) -> void:
	save.state = save.new_game_state()
	save.state.world_state = world.duplicate(true)
	save.state.completed_missions = completed.duplicate()
	if completed.has("M03"):
		save.state.cutscenes_viewed.append("CS-003")


func _open(path: String):
	var scene = load(path).instantiate()
	root.add_child(scene)
	for i in 4:
		await process_frame
	return scene


func _close(scene) -> void:
	root.remove_child(scene)
	scene.free()


func _child(scene, script_path: String):
	for child in scene.get_children():
		if child.get_script() != null and child.get_script().resource_path == script_path:
			return child
	return null
