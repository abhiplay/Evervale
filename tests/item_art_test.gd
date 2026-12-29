extends SceneTree
## Every item has a painted icon of its own, every picture an item or a clue opens exists, and the hooded woman is drawn when she speaks.
## Run: Godot --headless --path . -s res://tests/item_art_test.gd

const PAINTED := ["clearing_tool", "miners_tool", "machete", "fishing_rod", "lantern", "trail_cache_key", "cabinet_key", "locket",
	"silas_notebook", "child_drawing", "specimen_list", "soil_token", "coco_slip", "seed_packet_old"]

var failures := 0


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures += 1


func _initialize() -> void:
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	items = items.get("items", items)
	for id in items:
		var item = items[id]
		if not item is Dictionary:
			continue
		check(ResourceLoader.exists(item.icon) and not item.icon.ends_with("icon_inventory.png"), "%s has an icon of its own" % id)
		for view in item.get("view", []):
			for key in ["image", "front", "back"]:
				if view.has(key):
					check(ResourceLoader.exists(view[key]), "%s opens %s" % [id, view[key].get_file()])
	for id in PAINTED:
		var icon: Image = load(items[id].icon).get_image()
		check(icon.get_size() == Vector2i(384, 384) and icon.get_pixel(0, 0).a == 0.0, "%s: 384 x 384 with a clear background" % id)
	for record in JSON.parse_string(FileAccess.get_file_as_string("res://data/evidence.json")).evidence:
		if record.has("front"):
			check(ResourceLoader.exists(record.front), "%s has its picture" % record.id)
	var folder: String = load("res://scripts/scene_dialogue.gd").PORTRAITS.get(load("res://scripts/finale.gd").SHE, "")
	check(folder != "" and ResourceLoader.exists(folder + "neutral.png"), "the hooded woman has a portrait")
	print("ITEM ART TEST PASSED" if failures == 0 else "%d CHECK(S) FAILED" % failures)
	quit(0 if failures == 0 else 1)
