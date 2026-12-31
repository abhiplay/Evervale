class_name CaveInterior
extends "res://scripts/exterior_home.gd"
## Inside the Hollow Cave. Two doors, both marked by the owner on the picture: the forest way (bottom centre, the dirt path end at (999, 889)) and the temple door (top left, the stone door at (518, 127), entered from the dirt in front of it). You arrive from the forest on the dirt east of the forest way, and from the temple on the band of dirt south-east of the door.


const PROPS_DATA := "res://data/cave_interior_props.json"
const WATER_DATA := "res://data/cave_interior_water.json"


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/cave_interior.webp"
	COLLISION_DATA = "res://data/cave_interior_collision.json"
	IMAGE_SIZE = Vector2(1670, 941)
	PLAYER_SCALE = PlayerCharacter.scale_for(104)
	SPAWN_DEFAULT = Vector2(1070, 858)
	SPAWNS = {
		"from_entrance": Vector2(1070, 858),
		"from_temple_stairs": Vector2(600, 248),
	}
	ARRIVES_FACING = {"from_entrance": Vector2.UP, "from_temple_stairs": Vector2.DOWN}
	GATE_RECT = Rect2(0, 0, 0, 0)
	EXITS = [
		{"rect": Rect2(972, 862, 54, 54), "scene": "res://scenes/CaveEntrance.tscn", "spawn": "from_interior"},
		# The stone door under the temple. It stays shut until the temple_stairs_open flag is set.
		{"rect": Rect2(491, 150, 54, 54), "scene": "res://scenes/TempleInterior.tscn", "spawn": "from_cave_stairs", "requires": "temple_stairs_open"},
	]
	HAS_DOOR = false
	MAP_PLACE = "forest"
	SCENE_ID = "cave_interior"


## The scene is a static picture, so the base class returns early here. The kit dressing in data/cave_interior_props.json is
## added after it: each prop goes into the sorted group by its base line, so the player passes behind it from above and in
## front of it from below. An entry may name a "region" of its image, so one cut-out can be sorted in slices with different base lines.
func _build_ground() -> void:
	super()
	_build_water()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PROPS_DATA))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("props"):
		push_error("[CaveInterior] Could not read %s" % PROPS_DATA)
		return
	for entry in parsed.props:
		var sprite := Sprite2D.new()
		sprite.name = "Prop_" + str(entry.id)
		sprite.texture = load(entry.image)
		sprite.centered = false
		if entry.has("region"):   # one slice of a bigger image: [x, y, w, h] in the image, foot is relative to the slice
			sprite.region_enabled = true
			sprite.region_rect = Rect2(entry.region[0], entry.region[1], entry.region[2], entry.region[3])
		sprite.position = Vector2(entry.pos[0], entry.pos[1])
		sprite.offset = -Vector2(entry.foot[0], entry.foot[1])
		_depth_root.add_child(sprite)
		for r in entry.get("collision", []):
			var body := StaticBody2D.new()
			body.name = "PropSolid_" + str(entry.id)
			body.position = sprite.position + Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
			var shape := CollisionShape2D.new()
			var rect_shape := RectangleShape2D.new()
			rect_shape.size = Vector2(r[2], r[3])
			shape.shape = rect_shape
			body.add_child(shape)
			add_child(body)


## The pool and the waterfall move: one polygon over each, from data/cave_interior_water.json, drawn with the shader over the
## picture (the picture is z -10) and under the sorted group. The shader only touches pixels that are water.
func _build_water() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(WATER_DATA))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[CaveInterior] Could not read %s" % WATER_DATA)
		return
	var shader: Shader = load(parsed.shader)
	var picture: Texture2D = load(PICTURE_PATH)
	for key in ["pool", "fall"]:
		var region: Dictionary = parsed[key]
		var points := PackedVector2Array()
		for p in region.polygon:
			points.append(Vector2(p[0], p[1]))
		var poly := Polygon2D.new()
		poly.name = "Water_" + key
		poly.polygon = points
		poly.uv = points
		poly.texture = picture
		poly.z_index = int(parsed.z_index)
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("mode", int(region.mode))
		for name in region.params:
			var value = region.params[name]
			material.set_shader_parameter(name, Vector2(value[0], value[1]) if value is Array else float(value))
		poly.material = material
		add_child(poly)
