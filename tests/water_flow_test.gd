extends SceneTree
## The moving water of the painted scenes (scripts/water_flow.gd, data/water_areas.json, shaders/flowing_water.gdshader): every scene with a river, a
## fall, the sea or a well has it, over the picture and under everything else; the water is marked, and the stones, bridge, dock and boat are not;
## a scene without water has none. In a window it also compares two moments: the water moves, the rest does not.
## Run: Godot --headless --path . -s res://tests/water_flow_test.gd      (marks and places only)
##      Godot --path . --resolution 1600x900 -s res://tests/water_flow_test.gd

const WF := preload("res://scripts/water_flow.gd")
const W := "res://scenes/woodland/"
## Scene, then places that are water, then places that are not (picture pixels).
const SCENES := [
	[W + "W06.tscn", [[959, 474]], [[959, 490], [950, 440]]],
	[W + "W07.tscn", [[570, 480]], [[588, 440], [500, 480], [585, 505]]],
	[W + "W09.tscn", [[1400, 150], [1200, 330], [880, 500], [800, 700], [480, 780]], [[708, 544], [794, 583], [881, 612], [962, 617], [636, 524], [400, 560], [1200, 620]]],
	[W + "W12.tscn", [[1090, 90], [960, 180], [860, 310], [990, 640], [1200, 740]], [[900, 430], [1044, 141], [946, 239], [1163, 769], [820, 580]]],
	[W + "W13.tscn", [[1100, 820], [1560, 600], [800, 780], [1350, 700]], [[975, 600], [1110, 640], [1302, 797], [1044, 556], [700, 450]]],
	[W + "W18.tscn", [[150, 700], [215, 820], [420, 890]], [[347, 861], [450, 560], [900, 600]]],
	["res://scenes/WorldMap.tscn", [[1261, 27], [1424, 208], [1569, 452], [1108, 371], [1352, 606], [1415, 674], [748, 497]], [[1397, 81], [1135, 407], [1109, 427], [1307, 520], [1261, 181], [1442, 362], [759, 479], [719, 90]]],
	["res://scenes/LighthouseFront.tscn", [[700, 40], [300, 230], [1540, 450]], [[1107, 250], [200, 400], [800, 500], [525, 148], [1455, 615]]],
	["res://scenes/Lake.tscn", [[300, 400], [700, 750], [200, 800]], [[700, 540], [570, 620], [600, 230], [1150, 700], [1100, 300]]],
	["res://scenes/LakeNW.tscn", [[700, 650], [1300, 600], [1100, 400]], [[440, 740], [800, 482], [1300, 250], [560, 520], [300, 600]]],
	["res://scenes/LakeSW.tscn", [[700, 200], [1300, 300], [1200, 420]], [[500, 330], [970, 470], [700, 540], [400, 520]]],
	["res://scenes/LakeSE.tscn", [[300, 250], [800, 100], [700, 500], [735, 640]], [[710, 575], [950, 260], [1000, 450], [300, 660]]],
	["res://scenes/Viewpoint.tscn", [[1500, 100], [1400, 300], [1350, 600]], [[907, 420], [1353, 102], [1180, 400], [1400, 860], [690, 430]]],
	["res://scenes/Riverbank.tscn", [[500, 500], [700, 700], [1450, 760]], [[190, 437], [280, 488], [1240, 660], [1110, 540], [600, 240], [965, 768]]],
	["res://scenes/Farm.tscn", [[930, 616], [1580, 40]], [[670, 510], [930, 645], [1430, 20], [590, 250]]],
	["res://scenes/Neighbourhood.tscn", [[809, 357], [1350, 652]], [[840, 340], [809, 375], [1350, 690], [700, 300]]],
	["res://scenes/OldMill.tscn", [[1540, 800], [1400, 480], [1460, 300]], [[1130, 520], [870, 300], [1460, 612], [1290, 640], [700, 600]]],
	["res://scenes/TownHall.tscn", [[410, 505], [540, 505]], [[474, 480], [474, 620], [800, 600]]],
	["res://scenes/MountainTrail.tscn", [[340, 150], [360, 260], [420, 345]], [[430, 425], [220, 150], [600, 330], [1400, 600]]],
	["res://scenes/SchoolGarden.tscn", [[742, 498], [830, 555]], [[800, 604], [806, 472], [480, 420]]],
	["res://scenes/Beach.tscn", [[1400, 300], [1250, 600], [1100, 200]], [[700, 400], [1250, 65], [910, 240], [1300, 780]]],
]
## The lake and the sea sway and glint; on the sea the waves also run up the sand.
const OPEN_WATER := ["LighthouseFront.tscn", "Lake.tscn", "LakeNW.tscn", "LakeSW.tscn", "LakeSE.tscn", "Viewpoint.tscn", "Beach.tscn"]
const DRY_SCENES := [W + "W01.tscn", W + "W08.tscn", W + "W20.tscn", "res://scenes/ExteriorHome.tscn", "res://scenes/CommunityGarden.tscn", "res://scenes/College.tscn", "res://scenes/CaveInterior.tscn", "res://scenes/CaveInterior_modular.tscn"]

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _open(path: String) -> Node:
	var save = root.get_node("/root/SaveSystem")
	save.save_path = "user://test_water_flow.json"
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	var scene = load(path).instantiate()
	if "dry_run" in scene:
		scene.dry_run = true
	root.add_child(scene)
	current_scene = scene
	for i in 3:
		await process_frame
	return scene


func _wet(entry: Dictionary, area: Rect2, mask: Image, at: Vector2) -> bool:
	var p := Vector2i((at - area.position) / WF.MASK_STEP)
	return Rect2i(Vector2i.ZERO, mask.get_size()).has_point(p) and mask.get_pixelv(p).r > 0.5


func _initialize() -> void:
	await process_frame
	WF.area_of("")
	check(WF._areas.size() == SCENES.size(), "every picture in the data is checked here (%d)" % WF._areas.size())
	for row in SCENES:
		print(row[0].get_file())
		var scene = await _open(row[0])
		var found := scene.find_children("WaterFlow", "Polygon2D", true, false)
		check(found.size() == 1, "has its moving water, once")
		if found.size() != 1:
			continue
		var water: Polygon2D = found[0]
		var picture := water.get_parent() as Sprite2D
		check(picture != null and picture.texture == water.texture and picture.z_index == -10 and water.z_index == 0 and water.z_as_relative, "lies on the picture, under everything that stands on it")
		var entry: Dictionary = WF.area_of(water.texture.resource_path)
		var area: Rect2 = WF.bounds(entry, water.texture.get_size())
		var mask: Image = WF.mask_image(entry, area)
		for p in row[1]:
			check(_wet(entry, area, mask, Vector2(p[0], p[1])), "%s is water" % [p])
		for p in row[2]:
			check(not _wet(entry, area, mask, Vector2(p[0], p[1])), "%s is not water" % [p])
		var look: ShaderMaterial = water.material
		var open_water: bool = row[0].get_file() in OPEN_WATER
		check((float(entry.get("look", {}).get("swell", 0.0)) > 0.0) == open_water and (look.get_shader_parameter("shore") != null) == open_water, "sways like open water" if open_water else "runs like a river")
		if entry.has("wash"):
			var shore: Image = WF.shore_image(entry, area, water.texture.get_size())
			var wet_at := Vector2i((Vector2(row[1][-1][0], row[1][-1][1]) - area.position) / WF.SHORE_STEP)
			check(shore.get_pixelv(wet_at).r > 0.0, "the shore is measured from the water's side")
		var fast := 0.0
		for p in entry.flow:
			fast = maxf(fast, maxf(absf(p[2]), absf(p[3])))
		check(fast > 0.0 and fast < WF.MAX_SPEED, "the current fits the flow picture (%d)" % fast)
		if DisplayServer.get_name() != "headless":
			await _compare(scene, water, row)
		scene.queue_free()
		await process_frame
	print("Scenes without a river")
	for path in DRY_SCENES:
		var scene = await _open(path)
		check(scene.find_children("WaterFlow", "Polygon2D", true, false).is_empty(), "%s has none" % path.get_file())
		scene.queue_free()
		await process_frame
	print("")
	print("ALL CHECKS PASSED" if failures.is_empty() else "%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


## The picture alone (everything else hidden), with each place brought to the middle: the brightest change over half a second.
func _compare(scene: Node, water: Polygon2D, row: Array) -> void:
	var view := SubViewport.new()
	view.size = Vector2i(24, 24)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var picture := water.get_parent().duplicate() as Sprite2D
	view.add_child(picture)
	for list in [row[1], row[2]]:
		for p in list:
			var reach := 3 if list == row[1] else 1 # still things can be thin, like the well's rope
			picture.position = Vector2(12, 12) - Vector2(p[0], p[1])
			for i in 3:
				await process_frame
			var first := view.get_texture().get_image()
			var change := 0.0
			for shot in 4:
				await create_timer(0.11).timeout
				var next := view.get_texture().get_image()
				for y in range(12 - reach, 12 + reach):
					for x in range(12 - reach, 12 + reach):
						change = maxf(change, absf(next.get_pixel(x, y).get_luminance() - first.get_pixel(x, y).get_luminance()))
			if list == row[1]:
				check(change > 0.004, "%s moves (%.3f)" % [p, change])
			else:
				check(change == 0.0, "%s stays still (%.3f)" % [p, change])
	view.queue_free()
