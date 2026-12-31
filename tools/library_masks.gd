extends SceneTree
## Draws the walk masks of the named library rooms from "mask_shapes" in data/library.json (the same shapes as
## scripts/gen_library_masks.py: walk rectangles are floor; solid rectangles and ellipses are drawn back over them).
## godot --headless --path . -s res://tools/library_masks.gd -- library_lounge library_study ...
## Name the rooms: a mask that was corrected by hand since (the balcony) would lose its corrections.


func _initialize() -> void:
	var rooms: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/library.json")).rooms
	for id in OS.get_cmdline_user_args():
		var room: Dictionary = rooms[id]
		var mask := Image.create(int(room.size[0]), int(room.size[1]), false, Image.FORMAT_RGBA8)
		mask.fill(Color.BLACK)
		for r in room.mask_shapes.get("walk", []):
			mask.fill_rect(Rect2i(r[0], r[1], r[2], r[3]), Color.TRANSPARENT)
		for r in room.mask_shapes.get("solid", []):
			mask.fill_rect(Rect2i(r[0], r[1], r[2], r[3]), Color.BLACK)
		for r in room.mask_shapes.get("ellipse", []):
			var middle := Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
			for y in range(int(r[1]), int(r[1] + r[3])):
				for x in range(int(r[0]), int(r[0] + r[2])):
					if ((Vector2(x + 0.5, y + 0.5) - middle) / Vector2(r[2] / 2.0, r[3] / 2.0)).length() <= 1.0:
						mask.set_pixel(x, y, Color.BLACK)
		mask.save_png(ProjectSettings.globalize_path(room.mask))
		print("wrote ", room.mask)
	quit()
