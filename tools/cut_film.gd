extends SceneTree
## Cuts the layers of the opening film out of their flat magenta (docs/art_requests/opening) into assets/cutscenes/opening.
## godot --headless --path . -s res://tools/cut_film.gd -- <picture> <out> [x,y,width,height] [x,y,width,height]   one layer: cropped to the first box,
##   without what is in the second, then to what is in it
## godot --headless --path . -s res://tools/cut_film.gd -- <picture> <out> eyes x,y,rx,ry;...      only soft ovals of a picture (the closed eyes)
## godot --headless --path . -s res://tools/cut_film.gd -- <picture> <out> whole                   a full painting, only turned into webp

const FROM := "res://docs/art_requests/opening/%s.png"
const TO := "res://assets/cutscenes/opening/%s.webp"
## Below this much magenta a pixel is solid; from the second on it is empty.
const SOLID := 0.02
const EMPTY := 0.8


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var picture := Image.load_from_file(ProjectSettings.globalize_path(FROM % a[0]))
	picture.convert(Image.FORMAT_RGBA8)
	var mode := a[2] if a.size() > 2 else ""
	if mode == "whole":
		picture.save_webp(TO % a[1], true, 0.93)
		quit()
		return
	if a.size() > 3 and mode != "eyes":
		var out := a[3].split_floats(",")
		picture.fill_rect(Rect2i(int(out[0]), int(out[1]), int(out[2]), int(out[3])), Color.MAGENTA)
	if mode == "eyes":
		_ovals(picture, a[3])
	else:
		if mode != "":
			var box := mode.split_floats(",")
			picture = picture.get_region(Rect2i(int(box[0]), int(box[1]), int(box[2]), int(box[3])))
		_clear_magenta(picture)
	var used := picture.get_used_rect()
	print(a[1], " cut from ", used)
	picture.get_region(used).save_webp(TO % a[1], true, 0.93)
	quit()


## Takes the magenta out of every pixel: how much of it shows is the pixel's transparency, and what is left is the paint's own colour.
func _clear_magenta(picture: Image) -> void:
	var data := picture.get_data()
	for i in range(0, data.size(), 4):
		var r := data[i] / 255.0
		var g := data[i + 1] / 255.0
		var b := data[i + 2] / 255.0
		var share := clampf((minf(r, b) - g - SOLID) / (EMPTY - SOLID), 0.0, 1.0)
		if share == 0.0:
			continue
		var paint := 1.0 - share
		if paint < 0.04:
			data[i + 3] = 0
			continue
		r = clampf((r - share) / paint, 0.0, 1.0)
		g = clampf(g / paint, 0.0, 1.0)
		b = clampf((b - share) / paint, 0.0, 1.0)
		b = minf(b, g * 0.8) # nothing in these layers is purple or pink
		r = minf(r, g * 2.6 + 0.03)
		data[i] = int(r * 255.0)
		data[i + 1] = int(g * 255.0)
		data[i + 2] = int(b * 255.0)
		data[i + 3] = int(paint * 255.0)
	picture.set_data(picture.get_width(), picture.get_height(), false, Image.FORMAT_RGBA8, data)


func _ovals(picture: Image, list: String) -> void:
	var ovals: Array = []
	for each in list.split(";"):
		ovals.append(each.split_floats(","))
	for y in picture.get_height():
		for x in picture.get_width():
			var alpha := 0.0
			for o in ovals:
				alpha = maxf(alpha, 1.0 - smoothstep(0.7, 1.0, Vector2((x - o[0]) / o[2], (y - o[1]) / o[3]).length()))
			var colour := picture.get_pixel(x, y)
			colour.a = alpha
			picture.set_pixel(x, y, colour)
