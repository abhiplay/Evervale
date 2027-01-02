extends SceneTree
## Woodland blocker art from the Figma import (assets/environments/woodland/blockers/, art key of data/woodland/W*.json blockers):
## every PNG loads with real alpha (transparent corners), each wired scene builds its pictures, the blocked picture shows while the
## route is shut and is replaced by the cleared one (or removed) when the flag opens, and the picture never changes collision.
## Run: Godot --headless --path . -s res://tests/figma_art_wood_test.gd

var Woodland
var failures: Array[String] = []
var save
const DIR := "res://assets/environments/woodland/blockers/"
## Stored only (not wired, see the report): they must still load with alpha.
const STORED := ["trail_leaf_mark", "w12_bridge_rail", "w20_barrier", "bridge_rail_small", "dirt_patch_cleared", "stone_ring_blocked",
	"stone_ring_cleared", "trunk_blocked", "trunk_cleared", "trunk_stump_cleared", "thorns_cleared"]
const WIRED := ["W02", "W05", "W06", "W10", "W17", "W19"]


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _alpha_ok(path: String) -> bool:
	var texture: Texture2D = Woodland.load_picture(path)
	if texture == null:
		return false
	var image := texture.get_image()
	var w := image.get_width()
	var h := image.get_height()
	for corner in [Vector2i(0, 0), Vector2i(w - 1, 0), Vector2i(0, h - 1), Vector2i(w - 1, h - 1)]:
		if image.get_pixelv(corner).a > 0.05:
			return false
	var transparent := 0
	var opaque := 0
	for y in range(0, h, 4):
		for x in range(0, w, 4):
			var a := image.get_pixel(x, y).a
			if a < 0.05:
				transparent += 1
			elif a > 0.95:
				opaque += 1
	return transparent > 0 and opaque > 0


func _initialize() -> void:
	await process_frame
	save = root.get_node("/root/SaveSystem")
	Woodland = load("res://scripts/woodland.gd")

	print("The PNG files")
	for name in STORED:
		check(_alpha_ok(DIR + name + ".png"), "%s loads with transparent corners" % name)

	print("The wired blockers")
	for id in WIRED:
		var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/woodland/%s.json" % id))
		var art_blockers: Array = []
		for b in raw.blockers:
			if b.has("art"):
				art_blockers.append(b)
		check(art_blockers.size() >= 1, "%s has a blocker with art" % id)
		for b in art_blockers:
			if not b.art.has("blocked"):
				# Painted in the scene itself; woodland_cleared_test opens these.
				check(b.art.has("cleared") and ResourceLoader.exists(b.art.cleared) and not b.get("open", {}).is_empty(), "%s %s has its cleared picture and its open ground" % [id, b.id])
				continue
			check(_alpha_ok(b.art.blocked), "%s %s blocked art loads with alpha" % [id, b.id])
			if String(b.art.blocked).ends_with("_overgrowth.png"):
				# Made from the bushes of the painting itself (tools/draw_overgrowth.gd).
				check(String(b.art.blocked).contains("/" + id.to_lower() + "_"), "%s %s uses the growth of its own painting" % [id, b.id])
			else:
				check(String(b.art.blocked).contains("/blockers/graded/") and FileAccess.file_exists(String(b.art.blocked).replace("blockers/graded/", "blockers/").replace(id.to_lower() + "_", "")), "%s %s uses the graded art and the original stays on disk" % [id, b.id])
			if b.art.has("cleared"):
				check(_alpha_ok(b.art.cleared), "%s %s cleared art loads with alpha" % [id, b.id])
			check(float(b.art.width) > 0.0 and b.art.pos[0] > 0 and b.art.pos[1] > 0, "%s %s has a size and a position" % [id, b.id])
			await _scene_swap(id, b)
	print("")
	if failures.is_empty():
		print("ALL CHECKS PASSED")
	else:
		print("%d CHECK(S) FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)


func _make(id: String):
	save.state = save.new_game_state()
	save.state.world_state["opening_stage"] = "done"
	save.state.pending_spawn = ""
	var scene = load("res://scenes/woodland/%s.tscn" % id).instantiate()
	scene.dry_run = true
	root.add_child(scene)
	for i in 3:
		await process_frame
	return scene


func _scene_swap(id: String, b: Dictionary) -> void:
	var scene = await _make(id)
	var flag: String = b.requires
	var entry: Dictionary = scene.blocker_art.get(b.id, {})
	check(not entry.is_empty() and entry.blocked != null, "%s builds the picture of %s" % [id, b.id])
	var inside := Vector2.ZERO
	for p in b.polygon:
		inside += Vector2(p[0], p[1])
	inside /= b.polygon.size()
	var was_walkable: bool = scene.is_walkable(inside)
	check(not Woodland.is_open(flag), "%s: %s is shut on a new game" % [id, flag])
	check(entry.blocked.visible, "%s blocked picture shows while shut" % b.id)
	check(entry.blocked.texture.get_width() * entry.blocked.scale.x > b.art.width - 1.0, "%s picture is drawn at its width" % b.id)
	check(entry.cleared == null or not entry.cleared.visible, "%s cleared picture hidden while shut" % b.id)
	check(not was_walkable, "%s collision holds while shut (middle of the polygon is solid)" % b.id)
	Woodland.open_route(flag)
	scene.refresh_routes()
	check(not entry.blocked.visible, "%s blocked picture gone once %s is set" % [b.id, flag])
	check(entry.cleared == null or entry.cleared.visible, "%s cleared picture shows once open" % b.id)
	check(not scene._blocker_active(b.id), "%s: blocker is no longer active once open" % b.id)
	Woodland.close_route(flag)
	scene.refresh_routes()
	check(entry.blocked.visible and not scene.is_walkable(inside), "%s comes back (picture and collision) when the flag is closed again" % b.id)
	scene.get_parent().remove_child(scene)
	scene.free()
	await process_frame
