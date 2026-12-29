extends SceneTree
## Cuts a walk sheet painted on flat green (rows of directions, columns of steps) into the game's strips.
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- lead <sheet.png> <character> <south,east,north> <figure height>
##   one strip per direction in assets/characters/<character>/walk_<direction>/, cells of 400x667, feet on row 640; the west ones are mirrors.
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- stand <sheet.png> <character> <south,south_east,east,north_east,north> <figure height>
##   one row of standing poses, saved as assets/characters/<character>/idle/idle_<direction>.png.
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- pair <front_back.png> <character> <side.png> <figure height>
##   front_back: rows south and north, each standing, 4, 5, 6, 7; side: rows standing, 1, 2, 3, 4 and standing, 5, 6, 7, 8. Steps 8, 1, 2, 3 of the
##   front and back are mirrored from 4 to 7. Saves the four walk strips and the standing poses of a leading character
##   (only front and back when the side sheet is "none").
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- poses <sheet.png> <character> <standing name>,<seated name> <figure height>
##   two figures side by side, painted at one scale, saved as assets/characters/<character>/<name>.png (420x667, feet on row 640).
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- npc <front_back.png> <name> <side.png>
##   the same two sheets for a townsperson: npcs/<name>_walk.png and _stand.png (rows down, left, right, up) and _idle.png.
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- npcfull <front.png> <name> <side.png> <back.png>
##   a townsperson whose two halves of the walk differ (a stick in one hand), so nothing is mirrored but the walk to the left. Each sheet has the
##   rows standing, 1, 2, 3, 4 and standing, 5, 6, 7, 8.
## godot --headless --path . -s res://tools/cut_walk_rows.gd -- npcstand <sheet.png> <name>
##   a townsperson who only stands: _stand.png and _idle.png from one row of south, south_east, east, north_east, north.
##
## Optional extras after the arguments: like=<sheet.png> matches the colours to a clean sheet of the same person;
## order=<direction>:5,2,3,4,1,6,7,8 puts painted frames in their right place in the walk.
## half=south,north uses painted frames 4 to 7 (right foot in front) and mirrors them for 8, 1, 2, 3, so both feet take the same step;
## the head is not mirrored. take=7,<sheet.png>,3,8,2,7 replaces step 7 by the figure in row 2, column 7 of a sheet of 3 rows and 8 columns.
## chin=0.19,0.3 is the end of the head in the front and the back view, as a part of the height; chin=0,0 mirrors the head as well (best when it is symmetrical). still=3 also saves step 3, feet together, as the standing pose. Straight front and back views only for half=. split: the sheet shows one direction in two rows of four.

const LEAD := Vector2i(400, 667)
const LEAD_FEET := 641
const NPC := Vector2i(291, 291)
const NPC_FEET := NPC.y - 30
const NPC_HEIGHT := 246.0
## Brightness, contrast and saturation given to every figure, so the people hold their own against the vivid scenes.
const GRADE := Vector3(1.08, 1.13, 1.33)
const FOLDER := "res://assets/characters/"

var failed := false
var order := {}
var half := []
var split := false
var take := []
var still := 0
## Where the head ends, as a part of the figure's height, in the front and the back view.
var chin := [0.19, 0.19]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(a[1]) if a[1].begins_with("res://") else a[1])
	sheet.convert(Image.FORMAT_RGBA8)
	_clear_green(sheet)
	for extra in a:
		if extra.begins_with("like="):
			var model := Image.load_from_file(ProjectSettings.globalize_path(extra.trim_prefix("like=")))
			model.convert(Image.FORMAT_RGBA8)
			_clear_green(model)
			_match_colours(sheet, model)
		if extra.begins_with("half="):
			half = Array(extra.trim_prefix("half=").split(","))
		if extra == "split":
			split = true
		if extra.begins_with("take="):
			take = Array(extra.trim_prefix("take=").split(","))
		if extra.begins_with("still="):
			still = int(extra.trim_prefix("still="))
		if extra.begins_with("chin="):
			chin = Array(extra.trim_prefix("chin=").split(",")).map(func(n): return float(n))
		if extra.begins_with("order="):
			var parts := extra.trim_prefix("order=").split(":")
			order[parts[0]] = Array(parts[1].split(",")).map(func(n): return int(n) - 1)
	match a[0]:
		"lead":
			var names := a[3].split(",")
			var cells := _cells(sheet, names.size(), 8) if not split else _cells(sheet, 2, 4)
			if split:
				cells = [cells[0] + cells[1]]
			if not take.is_empty():
				var other := Image.load_from_file(ProjectSettings.globalize_path(take[1]))
				other.convert(Image.FORMAT_RGBA8)
				_clear_green(other)
				_match_colours(other, sheet)
				var figure: Image = _cells(other, int(take[2]), int(take[3]))[int(take[4]) - 1][int(take[5]) - 1]
				# The two sheets are painted at different sizes.
				var z: float = cells[0][int(take[0]) - 1].get_height() / float(figure.get_height())
				figure.resize(roundi(figure.get_width() * z), roundi(figure.get_height() * z), Image.INTERPOLATE_LANCZOS)
				cells[0][int(take[0]) - 1] = figure
			for r in names.size():
				if order.has(names[r]):
					cells[r] = order[names[r]].map(func(i): return cells[r][i])
				_lead_strip(cells[r], a[2], names[r], float(a[4]))
		"stand":
			var names := a[3].split(",")
			var row: Array = _cells(sheet, 1, names.size())[0]
			for i in names.size():
				_save_both(_frames([row[i]], LEAD, LEAD_FEET, float(a[4])), names[i], func(d): return "%s%s/idle/idle_%s.png" % [FOLDER, a[2], d], 1)
		"npcstand":
			var row: Array = _cells(sheet, 1, 5)[0]
			_npc_stand([0, 2, 4].map(func(i): return _frames([row[i]], NPC, NPC_FEET, NPC_HEIGHT)[0]), a[2])
		"npc":
			var rows := _pair(sheet, a[3], NPC, NPC_FEET, NPC_HEIGHT)
			_npc([rows.south, rows.east, rows.north], a[2])
		"npcfull":
			var views := [_full(sheet, NPC, NPC_FEET, NPC_HEIGHT)]
			for path in [a[3], a[4]]:
				var other := Image.load_from_file(ProjectSettings.globalize_path(path))
				other.convert(Image.FORMAT_RGBA8)
				_clear_green(other)
				_match_colours(other, sheet)
				views.append(_full(other, NPC, NPC_FEET, NPC_HEIGHT))
			_npc(views, a[2])
		"pair":
			var rows := _pair(sheet, a[3], LEAD, LEAD_FEET, float(a[4]))
			for direction in rows:
				_save_both(rows[direction].slice(1), direction, func(d): return "%s%s/walk_%s/walk_%s.png" % [FOLDER, a[2], d, d], 8)
				_save_both([rows[direction][0]], direction, func(d): return "%s%s/idle/idle_%s.png" % [FOLDER, a[2], d], 1)
		"poses":
			var row: Array = _cells(sheet, 1, 2)[0]
			for i in 2:
				var pose: Image = _frames([row[i]], Vector2i(420, 667), LEAD_FEET, float(a[4]), true, row[0].get_height())[0]
				# The cut lines up heads; a seated figure must rest on the ground line instead.
				var used := pose.get_used_rect()
				var set_down := Image.create(420, 667, false, Image.FORMAT_RGBA8)
				set_down.blit_rect(pose, used, Vector2i(used.position.x, LEAD_FEET - used.size.y))
				_save(set_down, "%s%s/%s.png" % [FOLDER, a[2], a[3].split(",")[i]])
	quit(1 if failed else 0)


func _lead_strip(row: Array, who: String, direction: String, height: float) -> void:
	var frames := _frames(row.slice(3, 7), LEAD, LEAD_FEET, height, true) if direction in half else _frames(row, LEAD, LEAD_FEET, height)
	if direction in half:
		var other := frames.map(_mirror_body.bind(chin[0 if direction == "south" else 1]))
		frames = [other[1], other[2], other[3], frames[0], frames[1], frames[2], frames[3], other[0]]
	_save_both(frames, direction, func(d): return "%s%s/walk_%s/walk_%s.png" % [FOLDER, who, d, d], 8)
	if still > 0:
		_save_both([frames[still - 1]], direction, func(d): return "%s%s/idle/idle_%s.png" % [FOLDER, who, d], 1)


## {south, north, east}: nine frames each, the standing one first.
func _pair(front_back: Image, side_path: String, cell: Vector2i, feet: int, height: float) -> Dictionary:
	var out := {}
	var cells := _cells(front_back, 2, 5)
	for r in 2:
		var painted := _frames(cells[r].slice(1), cell, feet, height, true, cells[r][0].get_height())
		var other := painted.map(_mirror_body.bind(chin[r]))
		out[["south", "north"][r]] = _frames([cells[r][0]], cell, feet, height, true) + [other[1], other[2], other[3], painted[0], painted[1], painted[2], painted[3], other[0]]
	if side_path == "none":
		return out
	var side := Image.load_from_file(ProjectSettings.globalize_path(side_path))
	side.convert(Image.FORMAT_RGBA8)
	_clear_green(side)
	_match_colours(side, front_back)
	out.east = _full(side, cell, feet, height)
	return out


## Nine frames, the standing one first, from the rows standing, 1, 2, 3, 4 and standing, 5, 6, 7, 8.
func _full(sheet: Image, cell: Vector2i, feet: int, height: float) -> Array:
	var cells := _cells(sheet, 2, 5)
	var walk := []
	for r in 2:
		walk.append_array(cells[r].slice(1))
	return _frames([cells[0][0]], cell, feet, height) + _frames(walk, cell, feet, height, false, (cells[0][0].get_height() + cells[1][0].get_height()) / 2)


func _save_both(frames: Array, direction: String, path: Callable, columns: int) -> void:
	_save(_strip(frames), path.call(direction))
	if direction.contains("east"):
		_save(_strip(frames.map(_mirror)), path.call(direction.replace("east", "west")))


func _npc(cells: Array, who: String) -> void:
	var lines := [cells[0], cells[1].map(_mirror), cells[1], cells[2]]
	var walk := Image.create(NPC.x * 8, NPC.y * 4, false, Image.FORMAT_RGBA8)
	for r in 4:
		for i in 8:
			walk.blit_rect(lines[r][i + 1], Rect2i(Vector2i.ZERO, NPC), Vector2i(i * NPC.x, r * NPC.y))
	_save(walk, "%snpcs/%s_walk.png" % [FOLDER, who])
	_npc_stand([cells[0][0], cells[1][0], cells[2][0]], who)


## The standing poses under each other: down, left, right, up. The first one alone is the idle.
func _npc_stand(poses: Array, who: String) -> void:
	var stand := Image.create(NPC.x, NPC.y * 4, false, Image.FORMAT_RGBA8)
	var lines := [poses[0], _mirror(poses[1]), poses[1], poses[2]]
	for r in 4:
		stand.blit_rect(lines[r], Rect2i(Vector2i.ZERO, NPC), Vector2i(0, r * NPC.y))
	_save(stand, "%snpcs/%s_stand.png" % [FOLDER, who])
	_save(poses[0], "%snpcs/%s_idle.png" % [FOLDER, who])


func _save(image: Image, path: String) -> void:
	image.fix_alpha_edges()
	if image.get_height() == LEAD.y:
		# The leads are drawn at about a fifth of this size: without the finest detail their edges do not break up as they move.
		var size := image.get_size()
		image.resize(roundi(size.x / 1.8), roundi(size.y / 1.8), Image.INTERPOLATE_LANCZOS)
		image.resize(size.x, size.y, Image.INTERPOLATE_CUBIC)
	image.adjust_bcs(GRADE.x, GRADE.y, GRADE.z)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	image.save_png(path)


func _mirror(frame: Image) -> Image:
	var turned: Image = frame.duplicate()
	turned.flip_x()
	return turned


## Mirrored below the chin, with the head as painted, so hair and face do not flip at every step. Only the columns of the head are kept:
## a raised shoulder beside it belongs to the body and is mirrored.
func _mirror_body(frame: Image, head := 0.19) -> Image:
	var turned := _mirror(frame)
	var used := frame.get_used_rect()
	var end := used.position.y + roundi(used.size.y * head)
	var top := frame.get_region(Rect2i(0, used.position.y, frame.get_width(), roundi(used.size.y * 0.12))).get_used_rect()
	if head <= 0.0:
		return turned
	# Beside the top of the head there is nothing but the mirrored hair.
	turned.fill_rect(Rect2i(0, 0, top.position.x - 1, used.position.y + roundi(used.size.y * 0.11)), Color(0, 0, 0, 0))
	turned.fill_rect(Rect2i(top.end.x + 1, 0, frame.get_width(), used.position.y + roundi(used.size.y * 0.11)), Color(0, 0, 0, 0))
	for y in range(used.position.y, end + 6):
		for x in range(top.position.x - 1, top.end.x + 1):
			turned.set_pixel(x, y, frame.get_pixel(x, y).lerp(turned.get_pixel(x, y), clampf((y - end) / 6.0, 0.0, 1.0)))
	return turned


func _strip(frames: Array) -> Image:
	var size: Vector2i = frames[0].get_size()
	var out := Image.create(size.x * frames.size(), size.y, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		out.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
	return out


## Every figure of a row at one scale, its head over the same column and at the same height but for a small bob. Seen from above,
## the front foot reaches below the foot line and the back foot stays above it, so the feet cannot carry the alignment.
func _frames(row: Array, cell: Vector2i, feet: int, height: float, centred := false, standing := 0) -> Array:
	var heights := row.map(func(f): return f.get_height())
	heights.sort()
	# The standing figure of the sheet gives the scale, if there is one: a stride seen from above is taller than the person.
	var z: float = height / (standing if standing > 0 else heights[heights.size() / 2])
	# The middle of the whole row sits in the middle of the cell, so a leaning side view is not pushed to one edge.
	var lean := 0.0
	for figure in row if not centred else []:
		lean += (figure.get_width() / 2.0 - _head_x(figure)) * z / row.size()
	var out := []
	for i in row.size():
		var figure: Image = row[i]
		var head := _head_x(figure) * z
		var part: Image = figure.duplicate()
		part.resize(roundi(figure.get_width() * z), roundi(figure.get_height() * z), Image.INTERPOLATE_LANCZOS)
		# Lowest with the legs apart, highest when they pass.
		var step := i + (3 if centred else 0)
		var bob := 0.008 * height * cos(step * PI / 2.0) if row.size() > 1 else 0.0
		var at := Vector2i(roundi(cell.x / 2.0 - lean - head), roundi(feet - height + bob))
		if at.y + part.get_height() - cell.y in [1, 2, 3, 4]:
			at.y = cell.y - part.get_height()
		if at.x < 1 or at.x + part.get_width() > cell.x - 1 or at.y < 1 or at.y + part.get_height() > cell.y:
			printerr("DOES NOT FIT: frame %d at %s size %s" % [i + 1, at, part.get_size()])
			failed = true
		var frame := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
		frame.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), at)
		out.append(frame)
	print("height spread %d..%d" % [heights[0], heights[-1]])
	return out


## Gives the sheet the average colour and contrast of the model, so every sheet of a person has the same colours.
func _match_colours(sheet: Image, model: Image) -> void:
	var from := _colours(sheet)
	var to := _colours(model)
	for y in sheet.get_height():
		for x in sheet.get_width():
			var c := sheet.get_pixel(x, y)
			if c.a == 0.0:
				continue
			for i in 3:
				c[i] = clampf((c[i] - from[0][i]) * clampf(to[1][i] / from[1][i], 0.8, 1.25) + to[0][i], 0.0, 1.0)
			sheet.set_pixel(x, y, c)


## The average and the spread of each colour channel over the figures.
func _colours(image: Image) -> Array:
	var sum := [0.0, 0.0, 0.0]
	var squares := [0.0, 0.0, 0.0]
	var count := 0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			if c.a > 0.9:
				count += 1
				for i in 3:
					sum[i] += c[i]
					squares[i] += c[i] * c[i]
	var middle := sum.map(func(v): return v / count)
	return [middle, range(3).map(func(i): return sqrt(maxf(0.0001, squares[i] / count - middle[i] * middle[i])))]


## The middle of the top fifth of a figure: the head.
func _head_x(figure: Image) -> float:
	var sum := 0.0
	var count := 0
	for y in figure.get_height() / 5:
		for x in figure.get_width():
			if figure.get_pixel(x, y).a > 0.5:
				sum += x
				count += 1
	return sum / maxi(1, count)


## The figures of the sheet as pictures, [row][column]. Each connected shape goes to the figure whose middle is nearest.
func _cells(sheet: Image, rows: int, columns: int) -> Array:
	var w := sheet.get_width()
	var h := sheet.get_height()
	var label := PackedInt32Array()
	label.resize(w * h)
	var shapes := []
	for start in w * h:
		if label[start] != 0 or sheet.get_pixel(start % w, start / w).a < 0.2:
			continue
		var pixels := PackedInt32Array([start])
		label[start] = 1
		var box := Rect2i(start % w, start / w, 1, 1)
		var k := 0
		while k < pixels.size():
			var p := pixels[k]
			k += 1
			var x := p % w
			var y := p / w
			box = box.expand(Vector2i(x, y))
			for n in [Vector2i(x - 1, y), Vector2i(x + 1, y), Vector2i(x, y - 1), Vector2i(x, y + 1)]:
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and label[n.y * w + n.x] == 0 and sheet.get_pixelv(n).a >= 0.2:
					label[n.y * w + n.x] = 1
					pixels.append(n.y * w + n.x)
		if pixels.size() > 12:
			shapes.append({"pixels": pixels, "box": box})
	var bodies := shapes.filter(func(s): return s.box.size.y > h / rows * 0.5)
	if bodies.size() != rows * columns:
		printerr("FOUND %d FIGURES, WANTED %d" % [bodies.size(), rows * columns])
		failed = true
		quit(1)
		return []
	bodies.sort_custom(func(m, n): return m.box.get_center().y < n.box.get_center().y)
	var out := []
	for r in rows:
		var line := bodies.slice(r * columns, (r + 1) * columns)
		line.sort_custom(func(m, n): return m.box.get_center().x < n.box.get_center().x)
		out.append(line.map(func(s): return _lift(sheet, s, shapes, bodies)))
	return out


func _lift(sheet: Image, body: Dictionary, shapes: Array, bodies: Array) -> Image:
	var own := Image.create(sheet.get_width(), sheet.get_height(), false, Image.FORMAT_RGBA8)
	for shape in shapes:
		var mine: bool = is_same(shape, body)
		if not mine and not shape in bodies:
			mine = body.box.grow(3).encloses(shape.box)
		if mine:
			for p in shape.pixels:
				own.set_pixel(p % own.get_width(), p / own.get_width(), sheet.get_pixel(p % own.get_width(), p / own.get_width()))
	return own.get_region(own.get_used_rect())


## Clear where the green is pure; at the rim of a figure the green is taken out of the colour. Olive and leaf-green cloth stays.
func _clear_green(image: Image) -> void:
	var w := image.get_width()
	var h := image.get_height()
	var clear := {}
	for y in h:
		for x in w:
			var c := image.get_pixel(x, y)
			if c.g > 0.14 and (c.g - maxf(c.r, c.b)) / c.g > 0.45:
				clear[y * w + x] = true
	for y in h:
		for x in w:
			if clear.has(y * w + x):
				image.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var rim := false
			for step in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)]:
				var n: Vector2i = Vector2i(x, y) + step
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and clear.has(n.y * w + n.x):
					rim = true
					break
			if rim:
				var c := image.get_pixel(x, y)
				var other := maxf(c.r, c.b)
				var spill := maxf(0.0, c.g - other)
				image.set_pixel(x, y, Color(c.r, minf(c.g, other), c.b, 1.0 - clampf(spill * 1.6, 0.0, 1.0)))
