extends SceneTree
## Makes the small maps that let the flat paintings of the opening film move (assets/cutscenes/story/<shot>_map.png).
## Red: how near a thing is (0 far, 1 close to the camera). Green: the car's windows, where the light of the passing trees runs.
## godot --headless --path . -s res://tools/make_story_maps.gd
## Corners are in hundredths of the picture's width and height. A shape covers the ones before it.

const TO := "res://assets/cutscenes/story/%s_map.png"
const SIZE := Vector2i(418, 235)
const INSIDE := 0.2 # the car's own walls

const SHOTS := {
	"ask": {
		"windows": [[0, 8, 6, 9, 7, 17, 4, 20, 0, 20], [47, 18, 56, 17, 58, 28, 57, 48, 45, 50, 43, 36], [65, 13, 70, 8, 85, 6.5, 88, 20, 87, 25, 80, 16, 72, 15, 66, 20], [90, 11, 99, 50, 95, 38, 91, 24]],
		"near": [
			[0.62, 60, 60, 61, 30, 66, 19, 74, 15, 83, 20, 90, 32, 100, 56, 100, 100, 60, 100, 60, 75],
			[0.6, 12, 25, 14, 6, 22, 0, 43, 0, 48, 14, 47, 25, 43, 30, 42, 45, 38, 52, 50, 66, 61, 75, 62, 100, 0, 100, 0, 58, 18, 52],
			[0.95, 24, 100, 25, 86, 33, 77, 42, 73, 51, 80, 60, 78, 70, 85, 78, 100]]},
	"hopeful": {
		"windows": [[24.5, 26, 32, 21, 31, 30, 29, 29], [80, 0, 100, 0, 100, 68, 94, 67, 90, 45]],
		"near": [
			[0.65, 27, 70, 30, 30, 36, 8, 48, 0, 58, 2, 68, 14, 76, 40, 84, 68, 94, 80, 100, 96, 100, 100, 36, 100, 35, 78],
			[1.0, 0, 0, 22, 0, 20, 28, 9, 36, 20, 54, 22, 65, 33, 75, 41, 100, 0, 100]]},
	"relief": {
		"windows": [[0, 37, 10, 38, 13, 42, 7, 50, 5, 72, 0, 73], [63, 28, 67, 30, 72, 52, 73, 72, 67, 72, 60, 48], [78, 5, 90, 0, 100, 0, 100, 81, 97, 81, 88, 40]],
		"near": [
			[0.62, 23, 30, 26, 10, 38, 0, 56, 0, 63, 14, 60, 38, 57, 56, 55, 68, 66, 77, 60, 100, 0, 100, 0, 94, 6, 80, 28, 74, 33, 62, 25, 50],
			[0.95, 50, 100, 60, 80, 78, 71, 92, 77, 100, 88, 100, 100]]},
	"sure": {
		"windows": [[43, 26, 60, 18, 78, 11, 84, 22, 92, 45, 93, 62, 86, 50, 74, 18, 60, 18, 54, 28, 48, 55, 45, 60], [95, 5, 100, 4, 100, 30, 97, 22]],
		"near": [
			[0.6, 50, 66, 49, 45, 54, 25, 64, 14, 74, 16, 83, 32, 91, 60, 100, 68, 100, 100, 58, 100, 55, 80],
			[0.68, 7, 22, 10, 8, 20, 0, 40, 0, 45, 14, 42, 26, 38, 45, 36, 54, 50, 72, 57, 88, 58, 100, 0, 100, 0, 60, 14, 53]]},
	"parked": {
		"windows": [[46.5, 13, 56, 7, 61, 12, 54, 17, 49, 30, 47, 28], [32, 20, 36, 18, 36, 46, 33, 46], [75, 8, 82, 3, 100, 3, 100, 62, 92, 60, 85, 45, 80, 25]],
		"near": [
			[0.6, 50, 60, 51, 35, 56, 18, 66, 12, 76, 22, 82, 45, 88, 58, 97, 62, 100, 78, 100, 100, 52, 100],
			[0.62, 5, 25, 8, 8, 16, 1, 30, 1, 35, 14, 32, 30, 28, 45, 40, 60, 48, 72, 52, 100, 0, 100, 0, 53, 13, 45],
			[0.95, 28, 100, 40, 84, 60, 78, 73, 79, 78, 72, 86, 71, 93, 78, 100, 79, 100, 100]]},
	"pets": {
		"windows": [[9, 17, 24, 17, 20, 24, 15, 34, 11, 32], [57, 36, 60, 22, 68, 8, 77, 0, 95, 0, 98, 15, 82, 18, 80, 28, 63, 30]],
		"near": [
			[0.5, 14, 40, 20, 22, 30, 12, 45, 13, 53, 30, 54, 45, 49, 60, 45, 78, 40, 100, 24, 100, 12, 72, 20, 52],
			[0.5, 58, 50, 60, 36, 66, 45, 77, 41, 79, 45, 78, 72, 55, 74],
			[0.72, 30, 100, 31, 82, 37, 76, 60, 71, 100, 68, 100, 100],
			[0.98, 0, 7, 8, 9, 13, 30, 13, 55, 9, 63, 10, 70, 20, 76, 26, 100, 0, 100],
			[0.98, 80, 25, 83, 17, 100, 15, 100, 100, 62, 100, 68, 84, 77, 76, 90, 72, 89, 63, 82, 60]]},
	"city": {
		"windows": [],
		"near": [
			[0.15, 0, 46, 100, 44, 100, 100, 0, 100], [0.3, 0, 58, 30, 56, 60, 62, 70, 62, 100, 58, 100, 100, 0, 100],
			[0.42, 60, 30, 70, 24, 71, 63, 60, 63], [0.42, 52, 43, 59, 41, 60, 63, 52, 63], [0.42, 88, 40, 97, 38, 97, 70, 80, 72, 80, 50],
			[0.6, 0, 74, 16, 72, 33, 76, 36, 88, 60, 82, 78, 88, 84, 92, 100, 80, 100, 100, 0, 100],
			[0.8, 0, 88, 10, 86, 18, 92, 34, 95, 44, 84, 66, 90, 67, 100, 0, 100]]},
}


func _initialize() -> void:
	for key in SHOTS:
		var near := _draw(SHOTS[key].near, INSIDE if key != "city" else 0.0)
		var windows := _draw(SHOTS[key].windows.map(func(shape): return [1.0] + shape), 0.0)
		var map := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
		for y in SIZE.y:
			for x in SIZE.x:
				var window := windows.get_pixel(x, y).r
				# What is outside the window is farther off than the car.
				var depth := near.get_pixel(x, y).r
				if depth < INSIDE + 0.1:
					depth *= 1.0 - window
				map.set_pixel(x, y, Color(depth, window * (1.0 - smoothstep(INSIDE + 0.05, 0.5, near.get_pixel(x, y).r)), 0.0))
		map.save_png(TO % key)
		print(key)
	quit()


## Shapes, the farthest first, with soft edges.
func _draw(shapes: Array, ground: float) -> Image:
	var svg := "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d' viewBox='0 0 100 100' preserveAspectRatio='none'>" % [SIZE.x, SIZE.y]
	svg += "<rect x='-5' y='-5' width='110' height='110' fill='%s'/>" % _grey(ground)
	for shape in shapes:
		var corners := PackedStringArray()
		for i in range(1, shape.size(), 2):
			corners.append("%s,%s" % [shape[i], shape[i + 1]])
		svg += "<polygon points='%s' fill='%s'/>" % [" ".join(corners), _grey(shape[0])]
	var image := Image.new()
	image.load_svg_from_string(svg + "</svg>")
	image.convert(Image.FORMAT_RGB8)
	image.resize(SIZE.x / 9, SIZE.y / 9, Image.INTERPOLATE_LANCZOS)
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_CUBIC)
	return image


func _grey(level: float) -> String:
	return "#" + Color(level, level, level).to_html(false)
