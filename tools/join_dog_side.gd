extends SceneTree
## Joins the four paintings of the dog's side walk (docs/art_requests/pets/sheets) into charlie_side.png: 8 steps, 2 rows of 4, for tools/cut_pet.gd.
## godot --headless --path . -s res://tools/join_dog_side.gd
## Each painting holds four dogs, two rows of two; the best painting of each step is taken. The body never moves in this walk, so every dog
## is placed by its nose (across) and by the paw that is lowest (the ground).

const SHEETS := "res://docs/art_requests/pets/sheets/charlie_side_"
const CELL := Vector2i(768, 512)
## Sheet and place in it, step by step.
const STEPS := [["1_to_4", 0], ["1_to_4", 1], ["3", 2], ["1_to_4", 3], ["5_and_6", 0], ["5_and_6", 2], ["5_to_8", 2], ["5_to_8", 3]]
## Where every nose and every lowest paw goes in its cell.
const NOSE := 722
const GROUND := 460


func _initialize() -> void:
	var out := Image.create(CELL.x * 4, CELL.y * 2, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 1, 0))
	for i in STEPS.size():
		var sheet := Image.load_from_file(ProjectSettings.globalize_path(SHEETS + STEPS[i][0] + ".png"))
		sheet.convert(Image.FORMAT_RGBA8)
		var place: int = STEPS[i][1]
		var part := sheet.get_region(Rect2i(Vector2i(place % 2 * CELL.x, place / 2 * CELL.y), CELL))
		var box := Rect2i()
		for y in CELL.y:
			for x in CELL.x:
				var c := part.get_pixel(x, y)
				if c.g - maxf(c.r, c.b) < 0.2:
					box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.expand(Vector2i(x + 1, y + 1)) if not box.has_point(Vector2i(x, y)) else box
		print("step %d: %s" % [i + 1, box])
		var dog := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
		dog.fill(Color(0, 1, 0))
		dog.blit_rect(part, box, Vector2i(NOSE - box.size.x, GROUND - box.size.y))
		out.blit_rect(dog, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 4 * CELL.x, i / 4 * CELL.y))
	out.save_png(SHEETS.trim_suffix("_") + ".png")
	quit()
