extends SceneTree
## Takes the photographs of the menu's first page (assets/ui/objectives/<id>.webp): the spot each objective is about, taken in the
## game itself as it stands at that point of the story, without Oliver, the HUD and the name tags. An objective step names its
## photograph with "picture" (data/missions.json).
## Run (it needs a window): Godot --path . -s res://tools/shoot_objectives.gd [-- <id> ...]

const OUT := "res://assets/ui/objectives/%s.webp"
const SIZE := Vector2(640, 368)
const MAIN := ["M01", "M02", "M03", "EV-MQ-002", "EV-MQ-003", "EV-MQ-004", "EV-MQ-005", "EV-MQ-006", "EV-MQ-007", "EV-MQ-008", "EV-MQ-009", "EV-MQ-010", "EV-MQ-011"]
const NIGHT := ["evflag_090_truth_understood"]
const RESTORED := ["evflag_090_truth_understood", "finale_met", "finale_tone_chosen", "finale_voices_passed", "evflag_095_five_flowers", "evflag_094_new_pact"]
## id: [mission, scene, middle of the picture, how much of the scene it is wide, flags, items]
const SHOTS := {
	"house": ["M01", "HomeFloor1", Vector2(700, 520), 900],
	"coco": ["M01", "HomeFloor1", Vector2(255, 830), 380],
	"charlie": ["M01", "HomeFloor1", Vector2(620, 440), 380],
	"boxes": ["M01", "ExteriorHome", Vector2(760, 560), 660],
	"supper": ["M02", "HomeFloor1", Vector2(1110, 790), 460, ["first_evening"]],
	"downstairs": ["M01", "HomeFloor1", Vector2(560, 620), 620],
	"henry": ["M02", "TownSquare", Vector2(760, 490), 460],
	"cafe": ["M03", "Cafe", Vector2(860, 480), 1000],
	"cafe_counter": ["M03", "Cafe", Vector2(1110, 350), 560],
	"plot": ["EV-MQ-002", "ExteriorHome", Vector2(530, 565), 260],
	"bedroom": ["EV-MQ-002", "BedroomUpstairs", Vector2(720, 610), 760],
	"flowers": ["EV-MQ-002", "woodland/W01", Vector2(1040, 480), 230, ["garden_plot_watered", "garden_quest_given", "henry_shed_told"]],
	"shed": ["EV-MQ-003", "CommunityGarden", Vector2(1210, 215), 560, ["shed_woman_seen", "shed_night_over"]],
	"waiting": ["EV-MQ-003", "HomeFloor1", Vector2(440, 610), 460, ["shed_woman_seen", "shed_can_returned"]],
	"front_garden": ["EV-MQ-002", "ExteriorHome", Vector2(560, 560), 720],
	"shed_things": ["EV-MQ-003", "CommunityGarden", Vector2(1170, 215), 500, ["shed_opened", "shed_woman_seen", "shed_night_over"]],
	"elder": ["EV-MQ-004", "TownSquare", Vector2(610, 580), 420],
	"rose": ["EV-MQ-004", "TownSquare", Vector2(1290, 490), 460],
	"villagers": ["EV-MQ-004", "TownSquare", Vector2(1080, 510), 760],
	"townsman": ["EV-MQ-004", "TownSquare", Vector2(1190, 550), 420],
	"noticeboard": ["EV-MQ-004", "TownSquare", Vector2(565, 510), 380],
	"professor": ["EV-MQ-004", "College", Vector2(975, 440), 620],
	"trail_clearing": ["EV-MQ-005", "woodland/W03", Vector2(1150, 530), 400],
	"trail_path": ["EV-MQ-005", "woodland/W04", Vector2(590, 320), 560],
	"trail_saw": ["EV-MQ-005", "woodland/W03", Vector2(1080, 545), 420],
	"trail_log": ["EV-MQ-005", "woodland/W04", Vector2(700, 390), 900],
	"trail_mossy": ["EV-MQ-005", "woodland/W05", Vector2(930, 140), 480],
	"trail_cache": ["EV-MQ-005", "woodland/W05", Vector2(1080, 310), 420, ["trail_hollow_found"]],
	"cabin": ["EV-MQ-006", "woodland/W06", Vector2(712, 470), 760],
	"cabin_room": ["EV-MQ-006", "HaleCabinInterior", Vector2(700, 470), 900, ["cabin_door_opened"]],
	"cabin_table": ["EV-MQ-006", "HaleCabinInterior", Vector2(760, 510), 440, ["cabin_door_opened"]],
	"cabin_clock": ["EV-MQ-006", "HaleCabinInterior", Vector2(728, 270), 360, ["cabin_door_opened"]],
	"cabin_chest": ["EV-MQ-006", "HaleCabinInterior", Vector2(880, 310), 380, ["cabin_door_opened"]],
	"cabin_mantel": ["EV-MQ-006", "HaleCabinInterior", Vector2(395, 320), 400, ["cabin_door_opened"]],
	"bridge": ["EV-MQ-009", "woodland/W12", Vector2(732, 400), 620],
	"river_stones": ["EV-MQ-009", "woodland/W12", Vector2(848, 640), 420],
	"deep_woods": ["EV-MQ-010", "woodland/W13", Vector2(836, 470), 860],
	"herbarium": ["EV-MQ-010", "woodland/W19", Vector2(980, 450), 460],
	"rose_arch": ["EV-MQ-010", "woodland/W19", Vector2(1250, 430), 520],
	"old_garden": ["EV-MQ-011", "woodland/W20", Vector2(877, 640), 560, NIGHT],
	"fountain": ["EV-MQ-011", "woodland/W20", Vector2(790, 400), 560, NIGHT],
	"garden_beds": ["EV-MQ-011", "woodland/W20", Vector2(1112, 640), 460, NIGHT + ["finale_met", "finale_tone_chosen", "finale_voices_passed"]],
	"lantern_square": ["EV-MQ-011", "TownSquare", Vector2(760, 500), 900, RESTORED],
	"home_evening": ["EV-MQ-011", "ExteriorHome", Vector2(748, 330), 760, RESTORED + ["lantern_evening_done"]],
}


func _initialize() -> void:
	await process_frame
	var save := root.get_node("/root/SaveSystem")
	save.save_path = "user://shoot_objectives.json"
	root.get_node("/root/Hud").visible = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	var wanted := OS.get_cmdline_user_args()
	for id in SHOTS:
		if not wanted.is_empty() and not wanted.has(id):
			continue
		var shot: Array = SHOTS[id]
		save.state = save.new_game_state()
		save.state.world_state["opening_stage"] = "done"
		save.state.world_state["house_task"] = "done"
		for flag in ["box_talk_done", "our_new_home_done"] + (shot[4] if shot.size() > 4 else []):
			save.state.world_state[flag] = true
		if id == "boxes":
			save.state.world_state.erase("our_new_home_done")
			save.state.world_state["moving_asked"] = true
		save.state.completed_missions = MAIN.slice(0, MAIN.find(shot[0]))
		if shot[0] != "M01":
			save.state.cutscenes_viewed.append("CS-003")
		if shot[0] == "EV-MQ-011":
			save.state.inventory["lantern"] = 1
		load("res://scripts/woodland.gd").open_all_routes()
		if shot[1] == "woodland/W04":
			save.state.world_state.erase("woodland_west_open") # the trunk he has still to cut
		load("res://scripts/mission_tracker.gd").update()
		change_scene_to_file("res://scenes/%s.tscn" % shot[1])
		await create_timer(0.7).timeout
		var scene := current_scene
		scene.player.visible = false
		scene.scene_dialogue.get_parent().visible = false
		if scene.has_node("AmbientEvents"):
			scene.get_node("AmbientEvents").visible = false
		for node in scene.find_children("*", "", true, false):
			var script: Script = node.get_script()
			if script != null and script.resource_path.get_file() in ["name_tags.gd", "destination_marker.gd"]:
				node.visible = false
			elif node is Label:
				node.visible = false
		# The rings that show where E works, and the glints on the flowers, are left out.
		for node in [scene] + scene.find_children("*", "Node2D", true, false):
			if "_rings" in node:
				node.set_process(false)
				node.set_physics_process(false)
				node._rings.clear()
				node.queue_redraw()
			elif String(node.name).begins_with("Glint_"):
				node.visible = false
			elif node.has_method("_draw_words"):
				node._words.visible = false
				if shot[4] == NIGHT:
					RenderingServer.canvas_item_clear(node.get_canvas_item())
		var view := Camera2D.new()
		view.zoom = Vector2.ONE * SIZE.x / float(shot[3])
		view.position = shot[2]
		scene.add_child(view)
		scene.camera.enabled = false
		view.make_current()
		await create_timer(0.2).timeout
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image = image.get_region(Rect2i(Vector2i((Vector2(image.get_size()) - SIZE) / 2.0), Vector2i(SIZE)))
		if shot[0] == "EV-MQ-011":
			image.convert(Image.FORMAT_RGBA8)
			image.adjust_bcs(1.45, 1.05, 1.1) # an evening that can still be read on the page
		image.save_webp(OUT % id, true, 0.88)
	print("done")
	quit()
