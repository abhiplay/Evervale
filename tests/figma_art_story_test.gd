extends SceneTree
## Checks the story art imported from the Figma "Game" page: the five cabin photographs (front and back), the Silas notebook
## pages, the unsent letter, and the Hale cabin kit. Cut-outs must load, be transparent at the corners and opaque in the middle.
## Only EV-PH-01's back is wired (data/evidence.json); the rest is stored. Run:
## Godot --headless --path . -s res://tests/figma_art_story_test.gd

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	print(("  ok   " if condition else "  FAIL ") + message)
	if not condition:
		failures.append(message)


func cutout(path: String, min_w: int, min_h: int, corners := true) -> Image:
	check(ResourceLoader.exists(path), "%s imports" % path.get_file())
	var tex = load(path)
	if not (tex is Texture2D):
		check(false, "%s loads" % path.get_file())
		return null
	var img: Image = tex.get_image()
	check(img.get_width() >= min_w and img.get_height() >= min_h, "%s is %dx%d" % [path.get_file(), img.get_width(), img.get_height()])
	if corners:
		var w := img.get_width(); var h := img.get_height()
		check(img.get_pixel(0, 0).a < 0.1 and img.get_pixel(w - 1, 0).a < 0.1 and img.get_pixel(0, h - 1).a < 0.1 and img.get_pixel(w - 1, h - 1).a < 0.1, "%s has transparent corners" % path.get_file())
		check(img.get_pixel(w / 2, h / 2).a > 0.99, "%s is opaque in the middle" % path.get_file())
	return img


func _initialize() -> void:
	await process_frame
	print("Cabin photographs")
	for i in range(1, 6):
		cutout("res://assets/items/photos/ph0%d_front.png" % i, 370, 340)
		cutout("res://assets/items/photos/ph0%d_back.png" % i, 370, 290)
	print("Silas notebook pages")
	for i in range(1, 9):
		cutout("res://assets/items/notebook/silas_page_%d.png" % i, 350, 450)
	print("Unsent letter")
	cutout("res://assets/items/letter_unsent.png", 1100, 1300)
	print("Cabin kit")
	for n in ["cabin_topdown", "oak_occluder", "ivy_canopy_occluder", "crate_idle", "crate_hover", "crate_pulse", "crate_done", "icon_inspect", "icon_document", "icon_mechanism", "icon_container"]:
		cutout("res://assets/cabin/kit/%s.png" % n, 90, 90, false)
	cutout("res://assets/cabin/kit/hale_cabin_kit_sheet.png", 1536, 1024, false)
	cutout("res://assets/cabin/kit/ground_path_tile_large.png", 1200, 1200)
	cutout("res://assets/cabin/kit/ground_path_tile_small.png", 300, 300, false)
	cutout("res://assets/cabin/kit/grass_tile.png", 314, 314, false)
	cutout("res://assets/cabin/kit/art_pass_board_reference.png", 1536, 1024, false)
	cutout("res://assets/environments/kit_reference/mine_cave_kit_sheet_opaque.png", 1774, 887, false)

	print("Existing art untouched")
	check(load("res://assets/items/ph01_front.png") != null and load("res://assets/items/photo_box_back.webp") != null, "ph01_front.png and photo_box_back.webp still exist")
	check((load("res://assets/cabin/hale_cabin_exterior.webp") as Texture2D).get_size() == Vector2(1672, 941), "hale_cabin_exterior.webp is unchanged at 1672x941")

	print("Wired: EV-PH-01 back")
	var data = root.get_node("/root/GameData")
	var photo: Dictionary = data.evidence["EV-PH-01"]
	check(photo.back == "res://assets/items/photos/ph01_back.png", "EV-PH-01 back points at the new card")
	check(photo.front == "res://assets/items/ph01_front.png", "EV-PH-01 front is still ph01_front.png")
	check(load(photo.back) is Texture2D and load(photo.front) is Texture2D, "both faces resolve")
	var viewer = root.get_node("/root/Hud").viewer
	viewer.show_item({"type": "photo", "title": photo.title, "front": photo.front, "back": photo.back})
	check(viewer.has_back(), "the viewer offers to turn the photo over")
	viewer.turn_over()
	for i in 60:
		await process_frame
	check(viewer.showing_back, "the viewer shows the back")
	viewer.hide()

	print("The unsent letter and the notebook")
	var items_text := FileAccess.get_file_as_string("res://data/items.json") + FileAccess.get_file_as_string("res://data/clues.json")
	check(load("res://scripts/ui/ui_data.gd").item("letter_unsent").get("view", [{}])[0].get("image", "") == "res://assets/items/letter_unsent.png", "the unsent letter shows its picture")
	check(["silas_page_4", "silas_page_5", "silas_page_8"].all(func(page): return not items_text.contains(page)), "no item or clue points at the notebook pages that give the story away")

	if failures.is_empty():
		print("ALL PASSED")
		quit(0)
	else:
		print("FAILURES: %d" % failures.size())
		quit(1)
