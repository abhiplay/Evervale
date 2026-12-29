extends SceneTree
## Cuts Coco out of her sheets on flat green (docs/art_requests/pets/cat_*.png) into assets/characters/coco_walk and coco_sit.png.
## godot --headless --path . -s res://tools/cut_cat.gd
## Standing and four walking steps per direction, on a canvas of 256 with her paws at FEET; west is east turned round.

const IN := "res://docs/art_requests/pets/"
const OUT := "res://assets/characters/coco_walk/"
const CANVAS := 256
const FEET := 224
## Paws to ears in canvas pixels: CocoFollower draws the canvas so that Oliver is 400 of them tall.
const TALL := 128.0
const SIT_CELL := 264
const SIT_TALL := 236.0
const Cutter := preload("res://tools/cut_items.gd")


func _initialize() -> void:
	var walk := _rows("cat_walk.png", 3)
	var side: Array = [walk[0][0]] + _rows("cat_side.png", 1)[0]
	for i in side.size():
		_save("east", i, _set_down(side[i], _head_top(side[i], true), _nose(side[i]), 216))
		var turned := (side[i] as Image).duplicate() as Image
		turned.flip_x()
		_save("west", i, _set_down(turned, _head_top(side[i], true), turned.get_width() - _nose(side[i]), 256 - 216))
	# Seen from the front and from behind the same paw was lifted twice: the other half of the walk has its legs turned round.
	var front: Array = walk[1]
	var steps := [front[0], front[1], front[2], front[3], _legs_turned(front[2], 0.64)]
	for i in 5:
		_save("south", i, _set_down(steps[i], _head_top(front[0], false), _middle(steps[i]), 128))
	var back: Array = walk[2]
	steps = [back[0], back[2], back[4], _legs_turned(back[2], 0.56), _legs_turned(back[4], 0.56)]
	for i in 5:
		_save("north", i, _set_down(steps[i], _head_top(back[0], false), _middle(steps[i]), 128))
	_sit()
	quit()


func _rows(file: String, rows: int) -> Array:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(IN + file))
	sheet.convert(Image.FORMAT_RGBA8)
	Cutter.clear_green(sheet)
	var out := []
	for i in rows:
		out.append([])
	var found: Array = Cutter.figures(sheet, 0.004)
	found.sort_custom(func(a, b): return a.box.position.x < b.box.position.x)
	for f in found:
		out[int(f.box.get_center().y * rows / sheet.get_height())].append(f.image)
	print("%s %s" % [file, out.map(func(r): return r.size())])
	return out


## The height of the tips of the ears: the highest point of the front third from the side, or of the picture's outer parts, beside the tail.
func _head_top(image: Image, from_side: bool) -> int:
	var w := image.get_width()
	for y in image.get_height():
		for x in range(int(w * 0.72) if from_side else 0, w):
			if not from_side and absf(x - w / 2.0) < w * 0.3:
				continue
			if image.get_pixel(x, y).a > 0.9:
				return y
	return 0


func _nose(image: Image) -> int:
	for x in range(image.get_width() - 1, 0, -1):
		for y in int(image.get_height() * 0.5):
			if image.get_pixel(x, y).a > 0.5:
				return x
	return 0


## The middle of the body across, a little above the legs.
func _middle(image: Image) -> int:
	var span := _span(image, int(image.get_height() * 0.6))
	return (span.x + span.y) / 2


func _span(image: Image, y: int) -> Vector2i:
	var first := -1
	var last := 0
	for x in image.get_width():
		if image.get_pixel(x, y).a > 0.5:
			if first < 0:
				first = x
			last = x
	return Vector2i(first, last)


## The same picture with everything below a part of its height turned round, about the middle of the body there.
func _legs_turned(image: Image, from: float) -> Image:
	var cut := int(image.get_height() * from)
	var span := _span(image, cut)
	var out := Image.create(image.get_width() + 40, image.get_height(), false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var to := x if y < cut else span.x + span.y - x
			if to + 20 >= 0 and to + 20 < out.get_width():
				out.set_pixel(to + 20, y, image.get_pixel(x, y))
	return out


## The figure on the canvas: ears TALL above the paws, the point at x of the figure on the column at_x.
func _set_down(image: Image, ears: int, x: int, at_x: int) -> Image:
	var k := TALL / (image.get_height() - ears)
	var small := image.duplicate() as Image
	small.resize(roundi(image.get_width() * k), roundi(image.get_height() * k), Image.INTERPOLATE_LANCZOS)
	var out := Image.create(CANVAS, CANVAS, false, Image.FORMAT_RGBA8)
	var at := Vector2i(at_x - roundi(x * k), FEET - small.get_height())
	if at.x < 0 or at.y < 0 or at.x + small.get_width() > CANVAS:
		printerr("DOES NOT FIT %s %s" % [at, small.get_size()])
	out.blit_rect(small, Rect2i(Vector2i.ZERO, small.get_size()), at)
	return out


func _save(way: String, i: int, image: Image) -> void:
	image.fix_alpha_edges()
	image.save_png(OUT + ("coco_idle_%s.png" % way if i == 0 else "coco_walk_%s_%d.png" % [way, i - 1]))


## Sitting: eight frames, 4 by 2, paws on the lower edge of their cells.
func _sit() -> void:
	var out := Image.create(SIT_CELL * 4, SIT_CELL * 2, false, Image.FORMAT_RGBA8)
	var rows := _rows("cat_sit.png", 2)
	var k: float = SIT_TALL / rows[0][0].get_height()
	for i in 8:
		var cat: Image = rows[i / 4][i % 4]
		cat.resize(roundi(cat.get_width() * k), roundi(cat.get_height() * k), Image.INTERPOLATE_LANCZOS)
		out.blit_rect(cat, Rect2i(Vector2i.ZERO, cat.get_size()), Vector2i(i % 4 * SIT_CELL + 82, (i / 4 + 1) * SIT_CELL - cat.get_height()))
	out.fix_alpha_edges()
	out.save_png("res://assets/characters/coco_sit.png")

