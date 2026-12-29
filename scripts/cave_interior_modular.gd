extends "res://scripts/exterior_home.gd"
## Inside the Hollow Cave, built from the modular kit in assets/environments/cave/modular/ and laid out in
## data/cave_interior_layout.json. The flat layers (void, dirt, rim ring, pond, waterfall, rails, light pools) are baked into
## one picture by tests/bake_cave_modular.gd; the solids come from data/cave_modular_collision.json (same layout file). The
## props are sorted by their feet so the player passes behind them from above and in front of them from below, and the pond
## and the waterfall move with the water shader. The earlier painted cave is kept as scenes/CaveInterior.tscn.

const LAYOUT_DATA := "res://data/cave_interior_layout.json"

var _layout: Dictionary


func _init() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT_DATA))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[CaveInterior] Could not read %s" % LAYOUT_DATA)
		return
	_layout = parsed
	PICTURE_PATH = _layout.picture
	COLLISION_DATA = _layout.collision
	IMAGE_SIZE = Vector2(_layout.image_size[0], _layout.image_size[1])
	PLAYER_SCALE = PlayerCharacter.scale_for(104)
	SPAWN_DEFAULT = _vec(_layout.spawns["default"])
	SPAWNS = {}
	for key in _layout.spawns:
		if key != "default":
			SPAWNS[key] = _vec(_layout.spawns[key])
	GATE_RECT = Rect2(0, 0, 0, 0)
	EXITS = []
	for e in _layout.exits:
		var exit := {"rect": Rect2(e.rect[0], e.rect[1], e.rect[2], e.rect[3]), "scene": e.scene, "spawn": e.spawn}
		if e.has("requires"):
			exit["requires"] = e.requires
		EXITS.append(exit)
	HAS_DOOR = false
	MAP_PLACE = "forest"
	SCENE_ID = "cave_interior"


func _vec(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


## The base class draws the baked picture (z -10). The water goes over it, and the props into the sorted group.
func _build_ground() -> void:
	super()
	_build_water()
	_build_props()


func _build_props() -> void:
	var grades: Dictionary = _layout.grades
	var shadow_texture := _shadow_texture()
	for entry in _layout.props:
		var texture: Texture2D = load(MODULAR_DIR + entry.image)
		var scale_f: float = entry.scale
		var foot := Vector2(texture.get_width() / 2.0, texture.get_height() - 3.0)
		var pos := _vec(entry.pos)
		var node := Node2D.new()
		node.name = "Prop_" + str(entry.id)
		node.position = pos
		_depth_root.add_child(node)
		if entry.has("shadow"):
			var shadow := Sprite2D.new()
			shadow.texture = shadow_texture
			shadow.scale = Vector2(entry.shadow[0], entry.shadow[1]) / 128.0
			shadow.position = Vector2(0, -entry.shadow[1] * 0.15)
			shadow.modulate = Color(0, 0, 0, 0.55)
			shadow.z_index = -1
			node.add_child(shadow)
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.centered = false
		sprite.scale = Vector2(scale_f, scale_f)
		sprite.offset = -foot
		var g: Array = grades[entry.get("grade", "glow")]
		sprite.modulate = Color(g[0], g[1], g[2])
		node.add_child(sprite)
		for r in _prop_solids(entry):
			var body := StaticBody2D.new()
			body.name = "PropSolid_" + str(entry.id)
			body.position = pos + Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
			var shape := CollisionShape2D.new()
			var rect_shape := RectangleShape2D.new()
			rect_shape.size = Vector2(r[2], r[3])
			shape.shape = rect_shape
			body.add_child(shape)
			add_child(body)


const MODULAR_DIR := "res://assets/environments/cave/modular/"


## A prop's footprint: its own list of [x, y, w, h] relative to the foot, or "solid" [w, h] standing on the foot.
func _prop_solids(entry: Dictionary) -> Array:
	if entry.has("collision"):
		return entry.collision
	if entry.has("solid"):
		return [[-entry.solid[0] / 2.0, -entry.solid[1], entry.solid[0], entry.solid[1]]]
	return []


## The pond, the pool under the waterfall and the fall move: a polygon over each (data layout "water"), drawn with the shader over
## the picture (z -10) and under the sorted group. The shader only touches pixels that are water.
func _build_water() -> void:
	var water: Dictionary = _layout.water
	var shader: Shader = load(water.shader)
	var picture: Texture2D = load(PICTURE_PATH)
	for key in water:
		var region = water[key]
		if typeof(region) != TYPE_DICTIONARY:
			continue
		var points := PackedVector2Array()
		if region.has("ellipse"):
			for i in 32:
				var a := TAU * i / 32.0
				points.append(Vector2(region.ellipse[0] + cos(a) * region.ellipse[2], region.ellipse[1] + sin(a) * region.ellipse[3]))
		else:
			for p in region.polygon:
				points.append(Vector2(p[0], p[1]))
		var poly := Polygon2D.new()
		poly.name = "Water_" + key
		poly.polygon = points
		poly.uv = points
		poly.texture = picture
		poly.z_index = int(water.z_index)
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("mode", int(region.mode))
		for name in region.params:
			var value = region.params[name]
			material.set_shader_parameter(name, Vector2(value[0], value[1]) if value is Array else float(value))
		poly.material = material
		add_child(poly)
