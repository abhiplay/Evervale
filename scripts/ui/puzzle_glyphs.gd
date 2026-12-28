extends RefCounted
## The line drawings on the puzzle tiles (symbol_puzzle.gd), besides its own leaf, fence and lens: clock hands, moon, wave, the five
## plants and the things on the evidence table. Drawn in code (placeholder art), gold lines only, so that no tile in a set stands
## out. Coordinates run from -1 to 1 across the tile. Loaded by path.

const HANDS := {"h12": 0, "h3": 1, "h6": 2, "h9": 3, "m00": 0, "m15": 1, "m30": 2, "m45": 3}


## Draws the glyph inside rect. False when there is none for this id (nothing is drawn).
static func draw(canvas: CanvasItem, id: String, rect: Rect2, color: Color) -> bool:
	var p := Pen.new(canvas, rect, color)
	if HANDS.has(id):
		_hand(p, HANDS[id], id.begins_with("h"))
		return true
	match id:
		"moon": _moon(p)
		"wave": _wave(p)
		"clearwort": _clearwort(p)
		"twinheart": _twinheart(p)
		"hearthroot": _hearthroot(p)
		"emberveil": _emberveil(p)
		"lanternlily": _lanternlily(p)
		"cloak": _cloak(p)
		"fabric": _fabric(p)
		"locket": _locket(p)
		"girl": _girl(p)
		"letter": _letter(p)
		"notebook": _notebook(p)
		"silas_papers": _silas_papers(p)
		"storm": _storm(p)
		"garden": _garden(p)
		"she_lived": _she_lived(p)
		_: return false
	return true


## Draws in tile coordinates.
class Pen:
	var canvas: CanvasItem
	var c: Vector2
	var r: float
	var w: float
	var color: Color

	func _init(on: CanvasItem, rect: Rect2, ink: Color) -> void:
		canvas = on
		c = rect.get_center()
		r = minf(rect.size.x, rect.size.y) * 0.5
		w = maxf(1.6, r * 0.085)
		color = ink

	func faint() -> Color:
		return Color(color, color.a * 0.55)

	## A line through the points [x, y, x, y, ...].
	func line(xy: Array, width := 1.0, ink := color) -> void:
		_stroke(_points(xy), width, ink)

	func shape(xy: Array, width := 1.0) -> void:
		line(xy + [xy[0], xy[1]], width)

	## A smooth curve through the points; closed joins the last to the first.
	func curve(xy: Array, closed := false, width := 1.0, ink := color) -> void:
		var pts := _points(xy)
		var n := pts.size()
		var out := PackedVector2Array()
		for i in (n if closed else n - 1):
			var a := pts[(i - 1 + n) % n] if closed else pts[maxi(i - 1, 0)]
			var d := pts[(i + 2) % n] if closed else pts[mini(i + 2, n - 1)]
			for k in 8:
				out.append(pts[i].cubic_interpolate(pts[(i + 1) % n], a, d, k / 8.0))
		out.append(pts[0] if closed else pts[n - 1])
		_stroke(out, width, ink)

	func ring(x: float, y: float, radius: float, width := 1.0, ink := color) -> void:
		canvas.draw_arc(c + Vector2(x, y) * r, radius * r, 0.0, TAU, 40, ink, w * width, true)

	func arc(x: float, y: float, radius: float, from: float, to: float, width := 1.0) -> void:
		canvas.draw_arc(c + Vector2(x, y) * r, radius * r, deg_to_rad(from), deg_to_rad(to), 28, color, w * width, true)

	func dot(x: float, y: float, radius: float) -> void:
		canvas.draw_circle(c + Vector2(x, y) * r, radius * r, color, true, -1.0, true)

	## A pointed leaf or petal growing from (x, y); 0 degrees points up, clockwise.
	func leaf(x: float, y: float, degrees: float, length: float, half: float, width := 0.8) -> void:
		var xy := []
		for i in 19:
			var t := (i if i < 10 else 18 - i) / 9.0
			var side := (sin(t * PI) * half) * (-1.0 if i < 10 else 1.0)
			var at := Vector2(side, -t * length).rotated(deg_to_rad(degrees))
			xy.append_array([x + at.x, y + at.y])
		line(xy, width)

	## A heart with its point at (x, y).
	func heart(x: float, y: float, degrees: float, s: float) -> void:
		var xy := []
		for i in 33:
			var t := PI + TAU * i / 32.0
			var at := Vector2(16.0 * pow(sin(t), 3.0), -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 17.0) / 16.0 * s
			at = at.rotated(deg_to_rad(degrees))
			xy.append_array([x + at.x, y + at.y])
		line(xy, 0.9)

	## The stitched sprig on the cloak and the cloth: a stem with pairs of small strokes.
	func sprig(from: Vector2, to: Vector2, pairs: int) -> void:
		line([from.x, from.y, to.x, to.y], 0.6)
		var along := (to - from).normalized()
		for i in pairs:
			var at := from.lerp(to, (i + 0.6) / pairs)
			for side in [-1.0, 1.0]:
				var end := at + (-along).rotated(side * 0.8) * 0.17
				line([at.x, at.y, end.x, end.y], 0.6)

	func _points(xy: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in range(0, xy.size(), 2):
			out.append(c + Vector2(xy[i], xy[i + 1]) * r)
		return out

	func _stroke(pts: PackedVector2Array, width: float, ink: Color) -> void:
		canvas.draw_polyline(pts, ink, w * width, true)


## A faint dial with one hand: the hour hand short and thick, the minute hand long and thin, up to the ticks.
static func _hand(p: Pen, quarter: int, hour: bool) -> void:
	p.ring(0, 0, 0.94, 0.8, p.faint())
	for i in 12:
		var out := Vector2.UP.rotated(TAU * i / 12.0)
		var inner := out * (0.72 if i % 3 == 0 else 0.82)
		p.line([inner.x, inner.y, out.x * 0.9, out.y * 0.9], 0.8 if i % 3 == 0 else 0.5, p.faint())
	var way := Vector2.UP.rotated(TAU * quarter / 4.0)
	var side := way.orthogonal()
	if hour:
		var tip := way * 0.52
		p.line([0, 0, tip.x, tip.y], 2.6)
		var a := way * 0.36 + side * 0.17
		var b := way * 0.36 - side * 0.17
		p.line([a.x, a.y, tip.x * 1.12, tip.y * 1.12, b.x, b.y], 1.5)
	else:
		p.line([-way.x * 0.2, -way.y * 0.2, way.x * 0.86, way.y * 0.86], 1.0)
	p.dot(0, 0, 0.13 if hour else 0.09)


static func _moon(p: Pen) -> void:
	var xy := []
	for i in 25:
		var out := Vector2.from_angle(deg_to_rad(lerpf(50.0, 310.0, i / 24.0))) * 0.85
		xy.append_array([out.x + 0.15, out.y])
	var from := (Vector2.from_angle(deg_to_rad(310.0)) * 0.85 - Vector2(0.5, 0.0)).angle()
	var reach := (Vector2.from_angle(deg_to_rad(310.0)) * 0.85 - Vector2(0.5, 0.0)).length()
	for i in range(1, 25):
		var inner := Vector2.from_angle(lerpf(from, -from - TAU, i / 24.0)) * reach + Vector2(0.5, 0.0)
		xy.append_array([inner.x + 0.15, inner.y])
	p.line(xy)


static func _wave(p: Pen) -> void:
	for row in 3:
		var xy := []
		for i in 33:
			var t := i / 32.0
			xy.append_array([lerpf(-0.88, 0.88, t), (row - 1) * 0.48 + sin(t * TAU * 2.0) * 0.14])
		p.line(xy, 1.1)


## A small open flower with clear petals.
static func _clearwort(p: Pen) -> void:
	for i in 5:
		p.leaf(0, -0.28, i * 72.0, 0.6, 0.2)
	p.dot(0, -0.28, 0.09)
	p.curve([0.0, 0.05, 0.04, 0.5, 0.0, 0.95])
	p.leaf(0.02, 0.8, 58, 0.46, 0.11)
	p.leaf(0.02, 0.8, -58, 0.46, 0.11)


## Heart-shaped leaves in a pair.
static func _twinheart(p: Pen) -> void:
	p.heart(-0.1, 0.3, -32, 0.55)
	p.heart(0.1, 0.3, 32, 0.55)
	p.curve([-0.1, 0.3, -0.02, 0.55, 0.0, 0.92])
	p.curve([0.1, 0.3, 0.02, 0.55, 0.0, 0.92])


## A sturdy plant, most of it root.
static func _hearthroot(p: Pen) -> void:
	p.line([0, -0.35, 0, 0.1], 1.9)
	for degrees in [-62.0, 0.0, 62.0]:
		p.leaf(0, -0.3, degrees, 0.62, 0.17)
	p.line([-0.8, 0.08, -0.16, 0.08], 0.6, p.faint())
	p.line([0.16, 0.08, 0.8, 0.08], 0.6, p.faint())
	p.curve([0, 0.1, -0.3, 0.28, -0.5, 0.5, -0.85, 0.6], false, 1.4)
	p.curve([0, 0.1, 0.3, 0.28, 0.5, 0.5, 0.85, 0.6], false, 1.4)
	p.curve([0, 0.1, -0.14, 0.5, -0.36, 0.92], false, 1.3)
	p.curve([0, 0.1, 0.14, 0.5, 0.36, 0.92], false, 1.3)
	p.line([0, 0.1, 0, 0.95], 1.3)


## Fine flowers hanging like a veil.
static func _emberveil(p: Pen) -> void:
	p.curve([-0.72, 0.95, -0.74, 0.1, -0.5, -0.6, 0.1, -0.82, 0.82, -0.58])
	var strands := [[-0.36, -0.7, 3], [-0.05, -0.79, 4], [0.27, -0.79, 4], [0.56, -0.7, 3], [0.82, -0.58, 2]]
	for s in strands:
		var end: float = s[1] + s[2] * 0.33
		p.line([s[0], s[1], s[0], end], 0.5)
		for k in s[2]:
			p.dot(s[0], s[1] + (k + 1) * 0.33, 0.085)
	p.leaf(-0.72, 0.6, 50, 0.4, 0.1)


## One pale bloom shaped like a lantern.
static func _lanternlily(p: Pen) -> void:
	p.curve([-0.6, 0.95, -0.62, 0.1, -0.4, -0.7, 0.0, -0.9, 0.22, -0.6])
	p.leaf(-0.6, 0.75, 38, 0.6, 0.11)
	p.curve([0.22, -0.6, -0.12, -0.36, -0.2, 0.02, 0.02, 0.36])
	p.curve([0.22, -0.6, 0.56, -0.36, 0.64, 0.02, 0.42, 0.36])
	p.curve([0.22, -0.6, 0.1, -0.1, 0.14, 0.36], false, 0.6)
	p.curve([0.22, -0.6, 0.34, -0.1, 0.3, 0.36], false, 0.6)
	p.line([0.02, 0.36, -0.06, 0.5, 0.12, 0.42, 0.22, 0.54, 0.32, 0.42, 0.5, 0.5, 0.42, 0.36])
	p.dot(0.22, 0.72, 0.07)


## A hooded cloak seen from behind, with the stitched sprigs.
static func _cloak(p: Pen) -> void:
	p.curve([-0.34, -0.3, -0.36, -0.65, 0.0, -0.95, 0.36, -0.65, 0.34, -0.3])
	p.curve([-0.34, -0.3, 0.0, -0.16, 0.34, -0.3])
	p.curve([-0.34, -0.3, -0.62, -0.1, -0.74, 0.4, -0.8, 0.92])
	p.curve([0.34, -0.3, 0.62, -0.1, 0.74, 0.4, 0.8, 0.92])
	p.curve([-0.8, 0.92, -0.4, 0.84, 0.0, 0.93, 0.4, 0.84, 0.8, 0.92])
	p.sprig(Vector2(0.0, 0.0), Vector2(0.0, 0.72), 4)


## A torn strip of cloth with the same stitching.
static func _fabric(p: Pen) -> void:
	p.curve([-0.5, -0.88, -0.1, -0.8, 0.3, -0.9, 0.6, -0.8])
	p.curve([-0.5, -0.88, -0.62, -0.3, -0.48, 0.2, -0.62, 0.6])
	p.curve([0.6, -0.8, 0.5, -0.2, 0.64, 0.2, 0.55, 0.5])
	p.line([-0.62, 0.6, -0.46, 0.5, -0.4, 0.88, -0.2, 0.58, -0.08, 0.95, 0.1, 0.6, 0.26, 0.82, 0.36, 0.52, 0.46, 0.7, 0.55, 0.5])
	p.sprig(Vector2(0.0, -0.66), Vector2(0.0, 0.4), 5)


static func _locket(p: Pen) -> void:
	p.curve([-0.8, -0.92, -0.62, -0.5, -0.08, -0.22], false, 0.7)
	p.curve([0.8, -0.92, 0.62, -0.5, 0.08, -0.22], false, 0.7)
	p.ring(0, -0.16, 0.1, 0.8)
	p.ring(0, 0.42, 0.48, 1.2)
	p.ring(0, 0.42, 0.34, 0.5)
	p.leaf(0, 0.64, 0, 0.44, 0.12, 0.7)


## A little girl's head and shoulders, with the bow in her hair.
static func _girl(p: Pen) -> void:
	p.arc(0, -0.15, 0.4, 0, 180)
	for side in [-1.0, 1.0]:
		p.curve([side * 0.4, -0.15, side * 0.22, -0.26, side * 0.06, -0.38, 0.0, -0.54], false, 0.8)
	p.arc(-0.16, -0.12, 0.08, 10, 170, 0.6)
	p.arc(0.16, -0.12, 0.08, 10, 170, 0.6)
	p.arc(0, 0.02, 0.1, 20, 160, 0.6)
	p.curve([-0.34, 0.3, -0.62, 0.22, -0.6, -0.2, -0.46, -0.58, 0.0, -0.74, 0.46, -0.58, 0.6, -0.2, 0.62, 0.22, 0.34, 0.3])
	p.shape([-0.32, -0.74, -0.62, -0.96, -0.66, -0.56], 0.9)
	p.shape([-0.32, -0.74, -0.04, -0.98, 0.0, -0.62], 0.9)
	p.curve([-0.78, 0.95, -0.62, 0.55, -0.18, 0.42, 0.18, 0.42, 0.62, 0.55, 0.78, 0.95])
	p.curve([-0.24, 0.42, 0.0, 0.6, 0.24, 0.42], false, 0.7)


static func _letter(p: Pen) -> void:
	p.shape([-0.62, -0.88, 0.62, -0.88, 0.62, 0.88, -0.62, 0.88])
	for i in 4:
		p.line([-0.38, -0.56 + i * 0.26, 0.38 if i < 3 else 0.02, -0.56 + i * 0.26], 0.7)
	p.ring(0.26, 0.54, 0.2, 1.0)
	p.dot(0.26, 0.54, 0.1)


static func _notebook(p: Pen) -> void:
	p.shape([-0.66, -0.86, 0.56, -0.86, 0.56, 0.8, -0.66, 0.8])
	p.line([-0.4, -0.86, -0.4, 0.8], 0.8)
	p.line([0.56, -0.74, 0.68, -0.7, 0.68, 0.92, -0.54, 0.92, -0.62, 0.8], 0.8)
	p.line([0.3, -0.86, 0.3, 0.8], 0.6)
	p.shape([-0.24, -0.54, 0.16, -0.54, 0.16, -0.2, -0.24, -0.2], 0.7)


## The notebook with loose letters behind it.
static func _silas_papers(p: Pen) -> void:
	p.shape([-0.9, -0.3, 0.12, -0.3, 0.12, 0.9, -0.9, 0.9])
	p.line([-0.68, -0.3, -0.68, 0.9], 0.8)
	p.shape([-0.5, 0.0, -0.08, 0.0, -0.08, 0.26, -0.5, 0.26], 0.7)
	p.line([-0.42, -0.3, -0.2, -0.92, 0.88, -0.54, 0.5, 0.56, 0.12, 0.43])
	p.line([-0.02, -0.6, 0.6, -0.38], 0.7)
	p.line([-0.1, -0.36, 0.5, -0.15], 0.7)
	p.line([0.12, -0.04, 0.42, 0.07], 0.7)


static func _storm(p: Pen) -> void:
	p.curve([-0.6, 0.12, -0.9, -0.1, -0.7, -0.42, -0.42, -0.44, -0.2, -0.84, 0.26, -0.8, 0.42, -0.46, 0.78, -0.42, 0.88, -0.06, 0.6, 0.12], true)
	p.line([0.12, 0.12, -0.12, 0.5, 0.12, 0.5, -0.08, 0.95], 1.2)
	for x in [-0.56, 0.42, 0.72]:
		p.line([x, 0.32, x - 0.16, 0.72], 0.8)


## An arch with a bed of young plants under it.
static func _garden(p: Pen) -> void:
	p.arc(0, -0.2, 0.72, 180, 360)
	p.arc(0, -0.2, 0.52, 180, 360, 0.7)
	for side in [-1.0, 1.0]:
		p.line([side * 0.72, -0.2, side * 0.72, 0.8])
		p.line([side * 0.52, -0.2, side * 0.52, 0.8], 0.7)
	p.line([-0.92, 0.8, 0.92, 0.8])
	for x in [-0.27, 0.0, 0.27]:
		var top := 0.3 if x != 0.0 else 0.12
		p.line([x, 0.8, x, top], 0.7)
		p.leaf(x, 0.62, -45, 0.24, 0.06, 0.6)
		p.leaf(x, 0.62, 45, 0.24, 0.06, 0.6)
		p.dot(x, top, 0.09)


## New growth from a cut trunk: what was thought lost lived on.
static func _she_lived(p: Pen) -> void:
	p.curve([-0.46, 0.3, 0.0, 0.18, 0.46, 0.3, 0.0, 0.42], true)
	p.curve([-0.46, 0.3, -0.5, 0.65, -0.8, 0.92])
	p.curve([0.46, 0.3, 0.5, 0.65, 0.8, 0.92])
	p.line([-0.16, 0.6, -0.18, 0.86], 0.7)
	p.line([0.16, 0.58, 0.2, 0.84], 0.7)
	p.curve([0.0, 0.3, 0.05, -0.1, 0.0, -0.45], false, 1.1)
	p.leaf(0.03, 0.0, -58, 0.52, 0.14)
	p.leaf(0.03, -0.14, 56, 0.56, 0.15)
	p.leaf(0.0, -0.42, 0, 0.5, 0.14)
