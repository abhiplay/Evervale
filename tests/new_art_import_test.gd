extends SceneTree
## Checks the art supplied for the apple, honey jar, rope, stone, the Town Square noticeboard and the Hale Cabin: the files
## exist and load, the icons and the noticeboard are transparent at the corners and opaque in the middle, the cabin art keeps
## its native size, the Town Square draws the noticeboard in place of the old placeholder and keeps its interaction and
## collision, and any item with one of the four ids points at its icon. Run:
## Godot --headless --path . -s res://tests/new_art_import_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func _initialize() -> void:
	await process_frame
	print("Item icons")
	var items: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/items.json"))
	for id in ["apple", "honey_jar", "rope", "stone"]:
		var path := "res://assets/items/%s.png" % id
		check(ResourceLoader.exists(path), "%s icon file imports" % id)
		var tex = load(path)
		check(tex is Texture2D and tex.get_size() == Vector2(384, 384), "%s icon is 384x384" % id)
		var img: Image = tex.get_image()
		check(img.get_pixel(0, 0).a == 0.0 and img.get_pixel(383, 383).a == 0.0, "%s icon has transparent corners" % id)
		check(img.get_pixel(192, 192).a > 0.99, "%s icon is opaque in the middle" % id)
		if items.has(id):
			check(items[id].get("icon", "") == path, "item %s uses its icon" % id)
		else:
			print("  note item '%s' is not defined in items.json; icon stored only" % id)

	print("Noticeboard")
	var board_path := "res://assets/environments/town/props/noticeboard.png"
	check(ResourceLoader.exists(board_path), "noticeboard art imports")
	var board: Texture2D = load(board_path)
	var bimg: Image = board.get_image()
	check(bimg.get_pixel(0, 0).a == 0.0 and bimg.get_pixel(board.get_width() - 1, 0).a == 0.0, "noticeboard has transparent corners")
	var square = load("res://scenes/TownSquare.tscn").instantiate()
	var sprite: Sprite2D = square.get_node_or_null("Prop_sandwich_board")
	check(sprite != null and sprite.texture.resource_path == board_path, "Town Square draws the noticeboard art")
	check(square.get_node_or_null("Solid_sandwich_board_base") is StaticBody2D, "the noticeboard keeps its collision body")
	check(not FileAccess.get_file_as_string("res://scripts/town_square.gd").find('"id": "noticeboard"') < 0, "the noticeboard interactable is still defined")
	square.free()

	print("Hale Cabin")
	for n in ["exterior", "interior"]:
		var cab: Texture2D = load("res://assets/cabin/hale_cabin_%s.webp" % n)
		check(cab != null and cab.get_size() == Vector2(1672, 941), "cabin %s loads at 1672x941" % n)
	check(FileAccess.file_exists("res://docs/CABIN_ART_NOTES.md"), "cabin art notes exist")

	print("")
	if failures.is_empty():
		print("PASS")
	else:
		print("FAILED: %d" % failures.size())
	quit(1 if not failures.is_empty() else 0)
