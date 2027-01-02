class_name CoupleTalk
extends RefCounted
## A talk between the player (Oliver) and his companion (Amelia) in the house. The companion comes from where
## she is looking round the house (amelia_explores.gd) or busy (amelia_at_home.gd), or in from the front door, and stands beside the player. Then the steps of the talk's data file play in order: a say step is a line of dialogue, and
## a show step opens an item in the viewer, where the talk waits until it is closed. HomePets plays data/our_new_home.json
## (CS-003) with it. The done flag and the cutscene id are saved at the end, so a talk plays once. (It was called BoxTalk
## while it also played the retired hidden-box talk.)
##
## The data keys still say "oliver_enters_at", "oliver_route" and "oliver_beside_amelia"; they now describe the companion.

signal step_started(index: int)

const ROUTE_SECONDS := 2.0
const SIDE_SECONDS := 1.2


## Plays the whole talk on host, the house floor. The player is out of control until it has ended.
## The cutscene id is added to the save's viewed cutscenes when the talk ends.
func play(host: Node2D, data_path: String, done_flag: String, cutscene_id: String) -> void:
	host.scripted = true
	var player_facing: Vector2 = host.sprite.facing
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	var companion := SceneWalkers.walker(host, PlayerCharacter.COMPANION_ANIMATIONS, PlayerCharacter.COMPANION_SIZE)
	var enters: Array = data.oliver_enters_at
	var exploring := host.get_node_or_null("AmeliaExplores")
	var in_house: bool = exploring != null and exploring.figure.visible
	var at_home := host.get_node_or_null("AmeliaAtHome")
	var stood: Vector2 = exploring.figure.position if in_house else (at_home.come() if at_home != null else Vector2.INF)
	var walks: bool = stood != Vector2.INF # she is here already
	if walks and not in_house:
		await host.get_tree().physics_frame # the ground she stood on is free again
		await host.get_tree().physics_frame
		host.click_walker.invalidate()
	companion.position = stood if walks else Vector2(enters[0], enters[1])
	var beside := _spot_beside(host, data.oliver_beside_amelia)
	var way: Array[Vector2] = []
	if walks:
		way = host.click_walker.route(companion.position, [beside] as Array[Vector2]) # before she is a solid figure herself
	host.add_figure(companion)
	if walks:
		for point in way:
			await SceneWalkers.walk_together(host, [[companion, point]], companion.position.distance_to(point) / host.PLAYER_SPEED)
	else:
		for point in data.oliver_route:
			var target: Array = point
			await SceneWalkers.walk_together(host, [[companion, Vector2(target[0], target[1])]], ROUTE_SECONDS)
		await SceneWalkers.walk_together(host, [[companion, beside]], SIDE_SECONDS)
	SceneWalkers.face_each_other(host, host.player, companion)
	var steps: Array = data.steps
	host.scene_dialogue.conversation(steps.filter(func(step): return step.has("say")).map(func(step): return [step.say]))
	for index in steps.size():
		step_started.emit(index)
		var step: Dictionary = steps[index]
		if step.has("show"):
			var item_id: String = step.show
			HudEvents.item_view_requested.emit(item_id)
			while HudEvents.screen_open:
				await host.get_tree().process_frame
		else:
			var speaker: String = step.say
			var lines: Array = step.lines
			await host.scene_dialogue.say(speaker, lines)
	if in_house:
		exploring.start_at(companion.position) # when she goes on looking round, it is from here
	companion.queue_free()
	host.sprite.face(player_facing)
	SaveSystem.state.world_state[done_flag] = true
	if cutscene_id != "" and not SaveSystem.state.cutscenes_viewed.has(cutscene_id):
		SaveSystem.state.cutscenes_viewed.append(cutscene_id)
	SaveSystem.save_game()
	MissionTracker.update()
	host.scripted = false


## The first of the offsets from the player that no wall or furniture covers. When none is free, the first offset anyway.
func _spot_beside(host: Node2D, offsets: Array) -> Vector2:
	var space := host.get_world_2d().direct_space_state
	var fallback := Vector2.ZERO
	for index in offsets.size():
		var offset: Array = offsets[index]
		var spot: Vector2 = host.player.position + Vector2(offset[0], offset[1])
		if index == 0:
			fallback = spot
		var query := PhysicsPointQueryParameters2D.new()
		query.position = spot
		query.collide_with_bodies = true
		if space.intersect_point(query).is_empty():
			return spot
	return fallback
