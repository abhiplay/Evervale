extends SceneTree
## Brightens the pictures of a scene and everything cut from them in the same way, so that the pieces still fit without a seam.
##   godot --headless --path . -s res://tools/brighten.gd -- <folder with the old pictures> <folder for the new ones> [scene]
## Both folders hold assets/environments/... as in the project. It starts from the old pictures (those of commit 59fc6fe): run on
## its own results it would brighten them again.
const LOOKS := {
	# scene: gain (how much the darkest parts are lifted; white stays white), colour (saturation), tint, what it covers
	"ExteriorHome": {"gain": 1.9, "colour": 1.12, "tint": Color(1.03, 1.0, 0.88), "files": ["home_exterior.png", "layers/ExteriorHome", "garden/plot_dry.png", "garden/plot_sprout.png", "garden/plot_watered.png",
			"garden/planted_bluebell.png", "garden/planted_daisy.png", "garden/planted_lavender.png", "garden/planter_box.png", "garden/pots_pair.png",
			"garden/pot_pink.png", "garden/pot_white.png", "garden/flower_border_lights.png", "garden/house_sign.png"]},
	"CommunityGarden": {"gain": 2.4, "colour": 1.12, "tint": Color(1.0, 1.0, 0.95), "files": ["garden/community_garden.webp", "layers/CommunityGarden"]},
	"MudClues": {"gain": 1.5, "colour": 1.35, "tint": Color(1.08, 0.98, 0.82), "files": ["garden/mud_footprints.png", "garden/fabric_paper.png", "garden/carved_tree.png"]},
	# It was painted lighter than the garden.
	"ShedOpen": {"gain": 1.35, "colour": 1.05, "tint": Color(0.95, 0.93, 0.9), "files": ["garden/shed_open.png"]},
	"CaveEntrance": {"gain": 2.9, "colour": 1.25, "tint": Color(1.03, 1.0, 0.84), "files": ["cave_entrance.webp", "layers/CaveEntrance"]},
	"TempleCourtyard": {"gain": 2.7, "colour": 1.45, "tint": Color(1.08, 1.0, 0.84), "files": ["temple_courtyard.webp", "layers/TempleCourtyard"]},
}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	for scene in LOOKS:
		if a.size() > 2 and a[2] != scene:
			continue
		for entry in LOOKS[scene].files:
			var path := "%s/assets/environments/%s" % [a[0], entry]
			if entry.get_extension() != "":
				_brighten(path, "%s/assets/environments/%s" % [a[1], entry], LOOKS[scene])
				continue
			for file in DirAccess.get_files_at(path):
				if file.ends_with(".png"):
					_brighten(path + "/" + file, "%s/assets/environments/%s/%s" % [a[1], entry, file], LOOKS[scene])
	quit()


func _brighten(from: String, to: String, look: Dictionary) -> void:
	var image := Image.load_from_file(from)
	image.convert(Image.FORMAT_RGBA8)
	var data := image.get_data()
	var gain: float = look.gain
	var colour: float = look.colour
	var tint: Color = look.tint
	for i in range(0, data.size(), 4):
		if data[i + 3] == 0:
			continue
		var r := data[i] / 255.0
		var g := data[i + 1] / 255.0
		var b := data[i + 2] / 255.0
		var k := gain / (1.0 + (gain - 1.0) * maxf(r, maxf(g, b)))
		var l := (r * 0.3 + g * 0.59 + b * 0.11) * k
		data[i] = clampi(roundi((l + (r * k - l) * colour) * tint.r * 255.0), 0, 255)
		data[i + 1] = clampi(roundi((l + (g * k - l) * colour) * tint.g * 255.0), 0, 255)
		data[i + 2] = clampi(roundi((l + (b * k - l) * colour) * tint.b * 255.0), 0, 255)
	var result := Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
	DirAccess.make_dir_recursive_absolute(to.get_base_dir())
	if to.ends_with(".webp"):
		result.convert(Image.FORMAT_RGB8)
		result.save_webp(to, true, 0.95)
	else:
		if image.get_size().x > 1500:
			result.convert(Image.FORMAT_RGB8)
		result.save_png(to)
