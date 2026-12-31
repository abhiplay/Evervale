extends TextureRect
## A SAMPLE of the opening film in 3D: the lane, the car, the garden and the house are modelled here in code and shaded like a drawing; Amelia, Oliver
## and Coco stay painted figures that stand in it. Two shots: the car comes up the lane, and they look at their new home.
## Not part of the game yet: tools/show_opening_3d.gd plays it. The film in the game is opening_film.gd.
##
## One unit is a metre. The front door is at (0, 0, 0) and looks toward +z; the garden wall is at z = 14, the lane at z = 18.

const TOON := "res://scripts/cutscenes/toon.gdshader"
const LEAVES := "res://scripts/cutscenes/leaves.gdshader"
const INK := "res://scripts/cutscenes/ink.gdshader"
const FIGURE := "res://scripts/cutscenes/figure.gdshader"
const SKY := "res://assets/cutscenes/opening/hill.webp"
const BACKS := "res://assets/cutscenes/opening/couple_back.webp"
const CAR_PICTURE := "res://assets/cutscenes/opening/car.webp"

const DRIVE := 7.0
const LENGTH := 15.0
const WALL := 14.0
const LANE := 18.0

var time := 0.0
## How many times finer than the window the set is drawn: more gives smoother lines and takes more of the graphics card.
var sharp := 1.0
var _view := SubViewport.new()
var _set := Node3D.new()
var _camera := Camera3D.new()
var _car: Node3D
var _wheels: Array[Node3D] = []
var _body: Node3D
var _pair: Node3D
var _rng := RandomNumberGenerator.new()
var _materials := {}


func _init() -> void:
	name = "Opening3D"
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_rng.seed = 12
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	# The game itself is 960 x 540 and is stretched to the window; the set is drawn in the window's own pixels.
	_view.size = Vector2(get_window().size) * sharp
	get_window().size_changed.connect(func(): _view.size = Vector2(get_window().size) * sharp)
	texture = _view.get_texture()
	_view.add_child(_set)
	_light()
	_ground()
	_house()
	_garden()
	_lane()
	_car = _build_car()
	_people()
	_camera.fov = 38.0
	_camera.near = 0.2
	_camera.far = 400.0
	_view.add_child(_camera)
	var ink := MeshInstance3D.new()
	ink.mesh = QuadMesh.new()
	ink.material_override = ShaderMaterial.new()
	ink.material_override.shader = load(INK)
	ink.extra_cull_margin = 10000.0
	ink.position.z = -1.0
	ink.material_override.render_priority = -10 # before the grass, which gets no outlines
	_camera.add_child(ink)
	show_at(0.0)


func _process(delta: float) -> void:
	time += minf(delta, 0.05)
	show_at(time)


## The whole picture at a moment.
func show_at(at: float) -> void:
	time = at
	# The car slows down and stops in front of the gate.
	var share := clampf(at / 6.4, 0.0, 1.0)
	var along := lerpf(-46.0, -7.5, 1.0 - pow(1.0 - share, 1.7))
	_car.position = Vector3(along, 0.0, LANE)
	for wheel in _wheels:
		wheel.rotation.z = -along / 0.34
	var bump := (sin(along * 2.1) * 0.012 + sin(along * 5.3) * 0.006) * (1.0 - share)
	_body.position.y = bump
	_body.rotation.z = bump * 0.5 - 0.02 * smoothstep(0.75, 0.95, share) * (1.0 - smoothstep(0.97, 1.0, share))
	_pair.visible = at >= DRIVE
	if at < DRIVE:
		# From low behind the car, round its side, up and over it toward the house.
		var go := smoothstep(0.0, 1.0, at / DRIVE)
		var angle := lerpf(deg_to_rad(192), deg_to_rad(76), go)
		var far := lerpf(7.2, 13.0, go)
		_camera.position = _car.position + Vector3(cos(angle) * far, lerpf(1.5, 5.2, pow(go, 0.55)), sin(angle) * far)
		_camera.look_at(_car.position + Vector3(lerpf(3.0, 4.5, go), lerpf(1.25, 1.6, go), lerpf(-0.5, -6.0, go)))
	else:
		var turn := (at - DRIVE) / (LENGTH - DRIVE)
		var go := lerpf(turn, smoothstep(0.0, 1.0, turn), 0.6)
		# Through the gate, up to them and round to the left, until the door is seen beside them.
		var angle := deg_to_rad(lerpf(87.0, 120.0, smoothstep(0.68, 1.15, go) * 1.3))
		var far := lerpf(10.6, 4.1, go)
		var eye := Vector3(-0.25, 0.0, 8.2)
		_camera.position = eye + Vector3(cos(angle) * far, lerpf(1.25, 2.15, go), sin(angle) * far)
		_camera.look_at(Vector3(lerpf(0.1, 0.9, go), lerpf(1.7, 2.0, go), lerpf(6.0, 0.0, go)))
		_pair.rotation.y = lerp_angle(0.0, atan2(_camera.position.x - _pair.position.x, _camera.position.z - _pair.position.z), 0.85)


# --- Light and sky ----------------------------------------------------------------------------------------------------------

func _light() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("f39a6b")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("a98bb5")
	world.environment.ambient_light_energy = 0.62
	world.environment.fog_enabled = true
	world.environment.fog_light_color = Color("f0a070")
	world.environment.fog_density = 0.0028
	world.environment.glow_enabled = true
	world.environment.glow_intensity = 0.35
	_view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffcf96")
	sun.light_energy = 0.62
	sun.rotation_degrees = Vector3(-24, -58, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_bias = 0.05
	_view.add_child(sun)
	# The painted evening sky of the first picture, bent round the set.
	var picture: Texture2D = load(SKY)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_texture = picture
	paint.disable_fog = true
	var sky := SurfaceTool.new()
	sky.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 48
	for i in steps:
		var a := TAU * i / steps
		var b := TAU * (i + 1) / steps
		# There and back again, so the two ends of the picture meet.
		var ua := absf(fposmod(a / PI + 0.35, 2.0) - 1.0)
		var ub := absf(fposmod(b / PI + 0.35, 2.0) - 1.0)
		var low_a := Vector3(cos(a) * 200, -4, sin(a) * 200)
		var low_b := Vector3(cos(b) * 200, -4, sin(b) * 200)
		var high := Vector3(0, 100, 0)
		for corner in [[low_a, ua, 0.265], [low_b, ub, 0.265], [low_b + high, ub, 0.0], [low_a, ua, 0.265], [low_b + high, ub, 0.0], [low_a + high, ua, 0.0]]:
			sky.set_uv(Vector2(corner[1], corner[2]))
			sky.add_vertex(corner[0])
	var dome := MeshInstance3D.new()
	dome.mesh = sky.commit()
	dome.material_override = paint
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(dome)


# --- Building blocks --------------------------------------------------------------------------------------------------------

func _paint(colour: String, second := "", pattern := 0, shine := 0.0, brush := 0.1) -> ShaderMaterial:
	var key := "%s %s %d %.2f %.2f" % [colour, second, pattern, shine, brush]
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = load(TOON)
		material.set_shader_parameter("paint", Color(colour))
		material.set_shader_parameter("second", Color(second if second != "" else colour))
		material.set_shader_parameter("pattern", pattern)
		material.set_shader_parameter("shine", shine)
		material.set_shader_parameter("brush", brush)
		_materials[key] = material
	return _materials[key]


func _add(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node


## Flat faces, each a list of three or four corners; the pattern on them is measured in metres.
func _faces(faces: Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face in faces:
		var across: Vector3 = (face[1] - face[0]).normalized()
		var normal: Vector3 = across.cross(face[2] - face[0]).normalized()
		var up := normal.cross(across)
		for i in range(1, face.size() - 1):
			for corner in [face[0], face[i], face[i + 1]]:
				tool.set_normal(normal)
				tool.set_uv(Vector2((corner - face[0]).dot(across), (corner - face[0]).dot(up)))
				tool.add_vertex(corner)
	return tool.commit()


## A box from its middle foot.
func _box(parent: Node3D, foot: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var h := size / 2.0
	var p := func(x: float, y: float, z: float): return Vector3(x * h.x, y * size.y, z * h.z)
	return _add(parent, _faces([
		[p.call(-1, 0, 1), p.call(1, 0, 1), p.call(1, 1, 1), p.call(-1, 1, 1)], [p.call(1, 0, -1), p.call(-1, 0, -1), p.call(-1, 1, -1), p.call(1, 1, -1)],
		[p.call(1, 0, 1), p.call(1, 0, -1), p.call(1, 1, -1), p.call(1, 1, 1)], [p.call(-1, 0, -1), p.call(-1, 0, 1), p.call(-1, 1, 1), p.call(-1, 1, -1)],
		[p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(-1, 1, -1)], [p.call(-1, 0, -1), p.call(1, 0, -1), p.call(1, 0, 1), p.call(-1, 0, 1)],
	]), material, foot)


func _ball(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var node := _add(parent, mesh, material, at)
	node.scale = size
	return node


func _rod(parent: Node3D, at: Vector3, radius: float, length: float, material: Material, turn := Vector3.ZERO, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = length
	mesh.radial_segments = 20
	var node := _add(parent, mesh, material, at)
	node.rotation_degrees = turn
	return node


## A shape drawn through rounded slices along x: each [x, half width, foot, top, squareness].
func _loft(parent: Node3D, slices: Array, material: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round_ := 28
	for slice in slices:
		for i in round_ + 1:
			var angle := TAU * i / round_
			var power: float = 2.0 / slice[4]
			var y := signf(sin(angle)) * pow(absf(sin(angle)), power)
			var z := signf(cos(angle)) * pow(absf(cos(angle)), power)
			tool.set_uv(Vector2(slice[0], angle))
			tool.add_vertex(Vector3(slice[0], lerpf(slice[2], slice[3], y * 0.5 + 0.5), z * slice[1]))
	for s in slices.size() - 1:
		for i in round_:
			var a := s * (round_ + 1) + i
			var b := a + round_ + 1
			for index in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	tool.generate_normals()
	return _add(parent, tool.commit(), material)


## Cards of leaves, blossom or grass: [place, size, direction it faces, lightness].
func _cards(parent: Node3D, cards: Array, bright: String, dark: String, upright := false, wind := 0.06) -> void:
	var material := ShaderMaterial.new()
	material.shader = load(LEAVES)
	if upright:
		var grass := Shader.new()
		grass.code = material.shader.code.replace("ROUGHNESS = 1.0;", "ROUGHNESS = 1.0; ALPHA = 0.999;")
		material.shader = grass
	material.set_shader_parameter("bright", Color(bright))
	material.set_shader_parameter("dark", Color(dark))
	material.set_shader_parameter("upright", upright)
	material.set_shader_parameter("wind", wind)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(corner)
		tool.add_vertex(Vector3(corner.x - 0.5, corner.y - (0.0 if upright else 0.5), 0.0))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = tool.commit()
	many.instance_count = cards.size()
	for i in cards.size():
		var card: Array = cards[i]
		var out: Vector3 = card[2].normalized()
		var side := out.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		many.set_instance_transform(i, Transform3D(Basis(side, out, side.cross(out)) * card[1], card[0]))
		many.set_instance_custom_data(i, Color(card[3], _rng.randf(), 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	parent.add_child(node)


## A round clump of leaves: more light on top than below.
func _clump(cards: Array, middle: Vector3, size: Vector3, count: int, card: float) -> void:
	for i in count:
		var out := Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()
		if out.y < -0.45:
			out.y = -out.y
		var at := middle + out * size * _rng.randf_range(0.82, 1.05)
		cards.append([at, card * _rng.randf_range(0.8, 1.25), out + Vector3(0, 0.25, 0), clampf(0.42 + out.y * 0.4 + _rng.randf_range(-0.18, 0.18), 0.0, 1.0)])


func _tree(at: Vector3, tall: float) -> void:
	var bark := _paint("7a4a2c", "4d2b1a", 3)
	var tree := Node3D.new()
	tree.position = at
	tree.rotation.y = _rng.randf() * TAU
	_set.add_child(tree)
	_rod(tree, Vector3(0, tall * 0.25, 0), 0.05 * tall, tall * 0.5, bark, Vector3.ZERO, 0.03 * tall)
	for i in 4:
		var turn := TAU * i / 4.0
		var limb := _rod(tree, Vector3(cos(turn) * 0.09, 0.56, sin(turn) * 0.09) * tall, 0.024 * tall, tall * 0.3, bark, Vector3.ZERO, 0.01 * tall)
		limb.rotation = Vector3(sin(turn) * 0.6, 0, -cos(turn) * 0.6)
	var cards: Array = []
	_clump(cards, Vector3(0, 0.8, 0) * tall, Vector3(0.23, 0.18, 0.23) * tall, 300, 0.115 * tall)
	for i in 5:
		var turn := TAU * i / 5.0 + 0.4
		_clump(cards, Vector3(cos(turn) * 0.22, 0.64 + 0.05 * (i % 2), sin(turn) * 0.22) * tall, Vector3(0.17, 0.13, 0.17) * tall, 170, 0.105 * tall)
	_cards(tree, cards, "d9b53c", "3d6a22")


func _bush(at: Vector3, size: Vector3, blossom := "") -> void:
	var cards: Array = []
	_clump(cards, at + Vector3(0, size.y * 0.42, 0), size * Vector3(0.5, 0.55, 0.5), 90, 0.3)
	_cards(_set, cards, "b9bf3a", "2f5a22")
	if blossom != "":
		var flowers: Array = []
		_clump(flowers, at + Vector3(0, size.y * 0.45, 0), size * Vector3(0.54, 0.6, 0.54), 26, 0.2)
		_cards(_set, flowers, blossom, Color(blossom).darkened(0.25).to_html(false))


# --- The land ---------------------------------------------------------------------------------------------------------------

func _height(x: float, z: float) -> float:
	# Flat where people are, hills behind the house and soft waves of field beyond the lane.
	var back := smoothstep(-14.0, -80.0, z) * (13.0 + 6.0 * sin(x * 0.045 + 1.0) + 3.0 * sin(x * 0.11))
	var front := smoothstep(26.0, 70.0, z) * (3.0 + 2.0 * sin(x * 0.06))
	return back + front


func _ground() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 4.0
	var wide := 60
	for j in wide:
		for i in wide:
			var x := (i - wide / 2) * step
			var z := (j - wide / 2) * step
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var at := Vector3(x + c[0] * step, 0, z + c[1] * step)
				at.y = _height(at.x, at.z)
				tool.set_uv(Vector2(at.x, at.z))
				tool.set_normal(Vector3(_height(at.x - 1, at.z) - _height(at.x + 1, at.z), 2.0, _height(at.x, at.z - 1) - _height(at.x, at.z + 1)).normalized())
				tool.add_vertex(at)
	_add(_set, tool.commit(), _paint("a9b23c", "6d8f2e", 4))
	# Woods on the hills.
	var woods: Array = []
	for i in 1500:
		var x := _rng.randf_range(-95, 95)
		var z := _rng.randf_range(-75, -20)
		if z > -30.0 and absf(x - 2.0) < 13.0:
			continue
		var y := _height(x, z)
		var big := _rng.randf_range(2.6, 4.6)
		for k in 3:
			woods.append([Vector3(x + _rng.randf_range(-1, 1), y + big * (0.45 + 0.32 * k), z), big * (1.05 - 0.2 * k), Vector3(_rng.randf_range(-0.5, 0.5), 1, 0.6), clampf(0.12 + 0.24 * k + _rng.randf_range(-0.1, 0.1), 0, 1)])
	_cards(_set, woods, "a9a83a", "2c4a1f", false, 0.02)
	# Grass and small flowers beside the lane and along the path.
	var grass: Array = []
	var white: Array = []
	var gold: Array = []
	for i in 9000:
		var x := _rng.randf_range(-50, 16)
		var z := _rng.randf_range(0.8, 27.0)
		if absf(z - LANE) < 2.0 or absf(z - WALL) < 0.3 or (z < WALL and absf(x - _path(z)) < 1.25) or (z > WALL and z < LANE and absf(x) < 1.6) or (z < 3.2 and x > -3.2 and x < 11.5):
			continue
		if z < WALL and absf(x) < 14 and _rng.randf() < 0.45:
			continue # a mown lawn
		var tall := _rng.randf_range(0.16, 0.26) if z < WALL else _rng.randf_range(0.28, 0.62)
		grass.append([Vector3(x, 0, z), tall, Vector3.UP, _rng.randf_range(0.2, 1.0)])
		if z > WALL and i % 14 == 0:
			(white if i % 28 == 0 else gold).append([Vector3(x, tall * 0.8, z), 0.17, Vector3.UP, 1.0])
	_cards(_set, grass, "dcc84a", "5f8a2c", true, 0.25)
	_cards(_set, white, "fff4dc", "e8d8b0")
	_cards(_set, gold, "ffcf3a", "e09a20")
	# Wheat beyond the lane.
	var wheat: Array = []
	for i in 7000:
		var x := _rng.randf_range(-60, 30)
		var z := _rng.randf_range(27, 46)
		wheat.append([Vector3(x, _height(x, z), z), _rng.randf_range(0.7, 1.05), Vector3.UP, _rng.randf_range(0.3, 1.0)])
	_cards(_set, wheat, "ffd25a", "c98a2a", true, 0.2)


## The garden path winds a little on its way from the gate (z = 14) to the steps (z = 3.6).
func _path(z: float) -> float:
	return sin((z - 3.6) / 10.4 * PI) * -0.7


func _lane() -> void:
	var faces: Array = []
	for i in 40:
		var x := -90.0 + i * 4.0
		faces.append([Vector3(x, 0.02, LANE + 1.8), Vector3(x + 4, 0.02, LANE + 1.8), Vector3(x + 4, 0.02, LANE - 1.8), Vector3(x, 0.02, LANE - 1.8)])
	faces.append([Vector3(-1.3, 0.025, LANE - 1.7), Vector3(1.3, 0.025, LANE - 1.7), Vector3(1.3, 0.025, WALL), Vector3(-1.3, 0.025, WALL)])
	_add(_set, _faces(faces), _paint("dba06a", "b87a4c", 5))
	for x in [-47, -40, -33, -26.5, -20, 14.5, 22]:
		_tree(Vector3(x + _rng.randf_range(-0.6, 0.6), 0, LANE - 5.2), _rng.randf_range(6.2, 7.6))
	for x in [-54, -45, 8, 18]: # none where the camera swings round the car
		_tree(Vector3(x, 0, LANE + 6.4), _rng.randf_range(6.0, 7.4))
	# A wooden fence along both sides, up to the garden wall.
	var wood := _paint("a8723f", "6e4526", 3)
	for side in [-3.3, 3.4]:
		for i in 28:
			var x := -62.0 + i * 2.6
			if side < 0.0 and x > -14.5:
				break
			_box(_set, Vector3(x, 0, LANE + side), Vector3(0.18, 1.15, 0.18), wood)
			for y in [0.42, 0.82]:
				_box(_set, Vector3(x + 1.3, y, LANE + side), Vector3(2.6, 0.13, 0.08), wood)


# --- The house --------------------------------------------------------------------------------------------------------------

## A roof with its ridge along x: over the box from `from` to `to` (x and z), eaves and ridge height; `hip`: how far the ridge ends stand in.
func _roof(from: Vector2, to: Vector2, eaves: float, ridge: float, hip := 0.0) -> void:
	var tiles := _paint("d8432a", "8f2418", 1, 0.0, 0.08)
	var over := 0.45
	var a := Vector3(from.x - over, eaves, to.y + over)
	var b := Vector3(to.x + over, eaves, to.y + over)
	var c := Vector3(to.x + over, eaves, from.y - over)
	var d := Vector3(from.x - over, eaves, from.y - over)
	var z := (from.y + to.y) / 2.0
	var left := Vector3(from.x - over + hip, ridge, z)
	var right := Vector3(to.x + over - hip, ridge, z)
	_add(_set, _faces([[a, b, right, left], [c, d, left, right]]), tiles)
	if hip > 0.0:
		_add(_set, _faces([[b, c, right], [d, a, left]]), tiles)
	else:
		var wall := _paint("f0d2a0")
		var inside := Vector3(over, 0, 0)
		_add(_set, _faces([[b - inside, c - inside, right - inside], [d + inside, a + inside, left + inside]]), wall)
	var edge := _paint("5a4038")
	_box(_set, Vector3((a.x + b.x) / 2.0, eaves - 0.16, a.z), Vector3(b.x - a.x, 0.16, 0.1), edge)
	_rod(_set, (left + right) / 2.0, 0.11, right.x - left.x, _paint("b5321f"), Vector3(0, 0, 90))


func _window(at: Vector3, wide: float, tall: float, panes: int) -> void:
	var frame := _paint("5b3420")
	_box(_set, at, Vector3(wide + 0.24, tall + 0.24, 0.1), frame)
	_box(_set, at + Vector3(0, 0.12, 0.03), Vector3(wide, tall, 0.1), _paint("ffb53a", "", 0, 0.85, 0.18))
	for i in range(1, panes):
		_box(_set, at + Vector3(-wide / 2.0 + wide * i / panes, 0.12, 0.08), Vector3(0.07, tall, 0.08), frame)
	_box(_set, at + Vector3(0, 0.12 + tall * 0.6, 0.08), Vector3(wide, 0.06, 0.08), frame)
	# Curtains.
	for side in [-1, 1]:
		_box(_set, at + Vector3(side * (wide / 2.0 - 0.16), 0.12, 0.05), Vector3(0.3, tall, 0.1), _paint("ffe2a8", "e0a860", 3, 0.35))
	_box(_set, at + Vector3(0, -0.1, 0.1), Vector3(wide + 0.4, 0.1, 0.26), _paint("e8d6b8"))


func _lantern(at: Vector3, size: float, reach: float) -> void:
	var iron := _paint("33241f")
	_box(_set, at, Vector3(0.24, 0.05, 0.24) * size, iron)
	_box(_set, at + Vector3(0, 0.05, 0) * size, Vector3(0.19, 0.3, 0.19) * size, _paint("ff9d2e", "", 0, 0.75, 0.25))
	_ball(_set, at + Vector3(0, 0.17, 0) * size, Vector3(0.2, 0.2, 0.2) * size, _paint("ffe08a", "", 0, 1.0, 0.0))
	for x in [-0.095, 0.095]:
		for z in [-0.095, 0.095]:
			_box(_set, at + Vector3(x, 0.05, z) * size, Vector3(0.03, 0.31, 0.03) * size, iron)
	_box(_set, at + Vector3(0, 0.34, 0) * size, Vector3(0.23, 0.04, 0.23) * size, iron)
	_rod(_set, at + Vector3(0, 0.43, 0) * size, 0.19 * size, 0.16 * size, iron, Vector3.ZERO, 0.03 * size)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 0.2 * size, 0.25)
	light.light_color = Color("ffae4a")
	light.light_energy = 0.55
	light.omni_range = reach
	_set.add_child(light)


func _house() -> void:
	var wall := _paint("f3d6a6", "", 0, 0.0, 0.05)
	var stone := _paint("e6d0ac", "", 0, 0.0, 0.07)
	_box(_set, Vector3(2.5, 0, -4), Vector3(11.6, 5.1, 8), wall)
	_roof(Vector2(-3.3, -8), Vector2(8.3, 0), 5.0, 7.7)
	# The wing on the right comes forward, with a lower roof.
	_box(_set, Vector3(10.2, 0, -2.2), Vector3(4.2, 3.0, 8.4), wall)
	_roof(Vector2(8.1, -6.4), Vector2(12.3, 2.0), 3.0, 4.7, 1.8)
	# A strip of roof over the ground-floor window.
	_add(_set, _faces([[Vector3(2.9, 2.85, 1.25), Vector3(8.2, 2.85, 1.25), Vector3(8.2, 3.6, 0), Vector3(2.9, 3.6, 0)]]), _paint("d8432a", "8f2418", 1, 0.0, 0.08))
	_box(_set, Vector3(5.5, 2.7, 1.22), Vector3(5.4, 0.15, 0.1), _paint("5a4038"))
	_window(Vector3(5.3, 3.75, 0.0), 2.3, 1.0, 3)
	_window(Vector3(5.2, 0.85, 0.0), 2.7, 1.45, 3)
	_window(Vector3(10.2, 0.85, 2.0), 1.8, 1.5, 2)
	# The porch: a step up, posts, a hipped roof, the double door and its lanterns.
	_box(_set, Vector3(0, 0, 1.5), Vector3(5.8, 0.36, 3.0), _paint("d9b98e", "a98a66", 2))
	_box(_set, Vector3(0, 0, 3.2), Vector3(2.7, 0.24, 0.5), stone)
	_box(_set, Vector3(0, 0, 3.6), Vector3(2.9, 0.12, 0.5), stone)
	for side in [-1, 1]:
		_box(_set, Vector3(side * 2.35, 0.36, 2.55), Vector3(0.55, 2.5, 0.55), stone)
		_box(_set, Vector3(side * 2.35, 0.36, 2.55), Vector3(0.72, 0.5, 0.72), stone)
		_box(_set, Vector3(side * 2.35, 2.6, 2.55), Vector3(0.72, 0.22, 0.72), stone)
	_box(_set, Vector3(0, 2.8, 1.5), Vector3(5.7, 0.25, 2.9), stone)
	_roof(Vector2(-2.85, 0), Vector2(2.85, 3.0), 3.0, 4.35, 1.9)
	_box(_set, Vector3(0, 0.36, 0.02), Vector3(1.85, 2.3, 0.12), _paint("4a2616"))
	for side in [-1, 1]:
		_box(_set, Vector3(side * 0.42, 0.36, 0.08), Vector3(0.8, 2.18, 0.1), _paint("8a4a26", "5e2f18", 3))
		for y in [0.55, 1.45]:
			_box(_set, Vector3(side * 0.42, y, 0.12), Vector3(0.5, 0.72, 0.08), _paint("9c5830"))
		_ball(_set, Vector3(side * 0.12, 1.42, 0.22), Vector3.ONE * 0.1, _paint("ffc84a", "", 0, 0.4))
		_lantern(Vector3(side * 1.45, 1.65, 0.24), 1.25, 5.0)
		_rod(_set, Vector3(side * 1.45, 0.62, 0.65), 0.2, 0.5, _paint("9a5c3c"), Vector3.ZERO, 0.32)
		_bush(Vector3(side * 1.45, 0.75, 0.65), Vector3(1.0, 1.0, 1.0))
	_box(_set, Vector3(6.6, 5.6, -5.6), Vector3(0.9, 2.9, 0.9), _paint("c98a62", "8e5a40", 6))


func _garden() -> void:
	var faces: Array = []
	for i in 13:
		var z := 3.8 + i * 0.8
		faces.append([Vector3(_path(z + 0.8) - 1.05, 0.03, z + 0.8), Vector3(_path(z + 0.8) + 1.05, 0.03, z + 0.8), Vector3(_path(z) + 1.05, 0.03, z), Vector3(_path(z) - 1.05, 0.03, z)])
	_add(_set, _faces(faces), _paint("d8b48c", "9c7a5c", 2))
	# The low garden wall, its gate posts with lanterns, and the open gate.
	var stone := _paint("c9ab88", "866a54", 6)
	var cap := _paint("e2cba6")
	for part in [[-8.1, 12.8], [8.1, 12.8]]:
		_box(_set, Vector3(part[0], 0, WALL), Vector3(part[1], 0.85, 0.35), stone)
		_box(_set, Vector3(part[0], 0.85, WALL), Vector3(part[1], 0.12, 0.5), cap)
	for side in [-1, 1]:
		_box(_set, Vector3(side * 1.85, 0, WALL), Vector3(0.62, 1.65, 0.62), stone)
		_box(_set, Vector3(side * 1.85, 1.65, WALL), Vector3(0.8, 0.14, 0.8), cap)
		_lantern(Vector3(side * 1.85, 1.79, WALL), 1.7, 6.0)
		_box(_set, Vector3(side * 1.5, 0.12, WALL - 0.65), Vector3(0.1, 1.0, 1.15), _paint("a8723f", "6e4526", 3))
		_bush(Vector3(side * 3.1, 0, WALL + 0.8), Vector3(1.6, 1.1, 1.0), "ffe9a0" if side < 0 else "fff4dc")
		_lantern(Vector3(side * 1.6, 0.45, 4.3), 1.2, 4.0)
		_rod(_set, Vector3(side * 1.6, 0.22, 4.3), 0.05, 0.45, _paint("33241f"))
	for spot in [[-3.9, 0.9, "ff7fae"], [-4.9, 1.0, "fff4dc"], [3.7, 0.9, "ff7fae"], [4.9, 0.9, ""], [6.0, 0.9, "ff8fb4"], [7.2, 1.0, "fff4dc"], [-2.9, 3.6, "ffb0c8"], [2.9, 3.6, "ffd060"], [12.9, 3.0, "ff7fae"]]:
		_bush(Vector3(spot[0], 0, spot[1]), Vector3(1.35, 1.05, 1.1), spot[2])
	for x in [-11.5, -8.5, 6.0, 9.5, 12.5]:
		_bush(Vector3(x, 0, WALL - 0.8), Vector3(1.9, 1.2, 1.2), "ff86b0" if int(x) % 2 == 0 else "")
	_tree(Vector3(8.8, 0, 7.6), 6.6)
	_tree(Vector3(-10.8, 0, 4.0), 7.2)
	_tree(Vector3(-13.2, 0, -5.0), 8.0)
	_tree(Vector3(15.5, 0, -3.0), 8.0)
	# The pergola on the left, with climbing roses, a table and its lantern.
	var wood := _paint("7d4a2a", "4f2c1a", 3)
	for x in [-9.0, -5.6]:
		for z in [3.4, 6.6]:
			_box(_set, Vector3(x, 0, z), Vector3(0.2, 2.6, 0.2), wood)
	for z in [3.4, 6.6]:
		_box(_set, Vector3(-7.3, 2.6, z), Vector3(4.4, 0.2, 0.16), wood)
	for i in 8:
		_box(_set, Vector3(-9.1 + i * 0.52, 2.8, 5.0), Vector3(0.12, 0.14, 4.2), wood)
	var vine: Array = []
	var roses: Array = []
	for i in 5:
		_clump(vine, Vector3(-9.0 + i * 0.6, 2.95, 6.2 - i * 0.5), Vector3(0.8, 0.35, 0.8), 60, 0.32)
		_clump(roses, Vector3(-9.0 + i * 0.6, 3.0, 6.2 - i * 0.5), Vector3(0.85, 0.42, 0.85), 34, 0.22)
	_cards(_set, vine, "a9b23c", "2f5a22")
	_cards(_set, roses, "ff7fb0", "c94a80")
	_lantern(Vector3(-7.3, 1.95, 5.0), 1.2, 5.0)
	_rod(_set, Vector3(-7.3, 0.72, 5.0), 0.8, 0.08, wood)
	_rod(_set, Vector3(-7.3, 0.36, 5.0), 0.08, 0.7, wood)
	# The bench.
	for y in [0.45, 0.72, 0.92]:
		_box(_set, Vector3(5.6, y, 6.0 - (0.0 if y < 0.5 else 0.25)), Vector3(1.8, 0.07 if y < 0.5 else 0.14, 0.45 if y < 0.5 else 0.06), _paint("b56a38", "7a4322", 3))
	for x in [4.8, 6.4]:
		_box(_set, Vector3(x, 0, 5.95), Vector3(0.07, 0.95, 0.5), _paint("2f2422"))


# --- The car ----------------------------------------------------------------------------------------------------------------

func _build_car() -> Node3D:
	var car := Node3D.new()
	_set.add_child(car)
	_body = Node3D.new()
	car.add_child(_body)
	var green := _paint("7f9440", "", 0, 0.0, 0.04)
	var cream := _paint("f6e6c2", "", 0, 0.0, 0.04)
	var chrome := _paint("e9dcc8", "", 0, 0.1, 0.05)
	var dark := _paint("33241f")
	# It drives toward +x: boot at -1.75, bonnet at 1.85.
	_loft(_body, [[-1.84, 0.03, 0.62, 0.66, 2.0], [-1.82, 0.42, 0.5, 0.78, 3.0], [-1.76, 0.62, 0.4, 0.92, 3.4], [-1.45, 0.72, 0.32, 1.02, 3.8], [-0.7, 0.76, 0.28, 1.05, 4.2], [0.5, 0.76, 0.28, 1.04, 4.2], [1.25, 0.72, 0.3, 1.0, 3.8], [1.7, 0.62, 0.36, 0.9, 3.2], [1.84, 0.42, 0.46, 0.76, 2.8], [1.86, 0.03, 0.6, 0.64, 2.0]], green)
	_loft(_body, [[-1.42, 0.5, 0.92, 1.0, 3.0], [-1.12, 0.6, 0.9, 1.42, 3.4], [-0.8, 0.63, 0.9, 1.58, 3.6], [-0.1, 0.64, 0.9, 1.62, 3.6], [0.38, 0.62, 0.9, 1.54, 3.6], [0.72, 0.58, 0.9, 1.22, 3.2], [0.96, 0.5, 0.9, 1.0, 3.0]], cream)
	# Round wings over the wheels.
	for x in [-1.12, 1.12]:
		for side in [-1, 1]:
			_ball(_body, Vector3(x, 0.6, side * 0.63), Vector3(1.0, 0.72, 0.42), green)
			var wheel := Node3D.new()
			wheel.position = Vector3(x, 0.34, side * 0.72)
			car.add_child(wheel)
			_rod(wheel, Vector3.ZERO, 0.34, 0.2, dark, Vector3(90, 0, 0))
			_rod(wheel, Vector3(0, 0, side * 0.03), 0.2, 0.2, cream, Vector3(90, 0, 0))
			_rod(wheel, Vector3(0, 0, side * 0.05), 0.09, 0.2, chrome, Vector3(90, 0, 0))
			_box(wheel, Vector3(0.13, -0.03, side * 0.135), Vector3(0.06, 0.06, 0.02), dark)
			_wheels.append(wheel)
	# Side windows, with a warm shine, and the doors' lines.
	var glass := _paint("6b5a5e", "", 0, 0.25, 0.2)
	for side in [-1, 1]:
		var z: float = side * 0.655
		_add(_body, _faces([[Vector3(-1.0, 1.08, z), Vector3(-0.3, 1.08, z), Vector3(-0.3, 1.45, z * 0.95), Vector3(-0.78, 1.45, z * 0.95)]]), glass)
		_add(_body, _faces([[Vector3(-0.2, 1.08, z), Vector3(0.62, 1.08, z * 0.98), Vector3(0.3, 1.45, z * 0.94), Vector3(-0.2, 1.45, z * 0.95)]]), glass)
		_box(_body, Vector3(-0.12, 0.92, side * 0.765), Vector3(0.16, 0.035, 0.04), chrome)
		_box(_body, Vector3(0, 0.62, side * 0.765), Vector3(2.2, 0.03, 0.03), chrome)
		_ball(_body, Vector3(1.72, 0.72, side * 0.46), Vector3(0.2, 0.24, 0.24), _paint("fff0b8", "", 0, 0.8))
		_ball(_body, Vector3(-1.79, 0.7, side * 0.46), Vector3(0.14, 0.2, 0.17), _paint("ff4a22", "", 0, 0.9))
		_ball(_body, Vector3(0.7, 1.1, side * 0.78), Vector3(0.08, 0.13, 0.17), chrome)
	for x in [-1.86, 1.88]:
		_rod(_body, Vector3(x, 0.42, 0), 0.055, 1.35, chrome, Vector3(90, 0, 0))
	_add(_body, _faces([[Vector3(0.93, 1.06, 0.46), Vector3(0.93, 1.06, -0.46), Vector3(0.62, 1.44, -0.42), Vector3(0.62, 1.44, 0.42)]]), glass)
	_box(_body, Vector3(-1.84, 0.56, 0), Vector3(0.03, 0.13, 0.42), cream)
	# The two of them and Coco, seen through the back window: the painting's own window.
	var pane := _figure(_body, CAR_PICTURE, Rect2(142, 262, 456, 202), 1.0)
	pane.rotation_order = EULER_ORDER_YXZ
	pane.rotation = Vector3(deg_to_rad(-34), deg_to_rad(-90), 0)
	pane.position = Vector3(-1.4, 1.28, 0)
	# The evening seen through the car, behind their heads.
	var evening := _box(pane, Vector3(0, -0.19, -0.02), Vector3(0.93, 0.36, 0.01), _paint("f2a868", "", 0, 0.5))
	evening.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The luggage.
	for z in [-0.5, 0.5]:
		_box(_body, Vector3(-0.25, 1.64, z), Vector3(1.25, 0.04, 0.04), chrome)
	var leather := _paint("a35a2e", "6e3a1c", 0)
	_box(_body, Vector3(-0.42, 1.68, 0.16), Vector3(0.72, 0.3, 0.68), leather)
	_box(_body, Vector3(-0.4, 1.98, 0.14), Vector3(0.6, 0.2, 0.5), _paint("7e4526"))
	_box(_body, Vector3(-0.42, 1.68, -0.36), Vector3(0.6, 0.28, 0.3), _paint("cf9a5a", "8a5c30", 3))
	_rod(_body, Vector3(-0.42, 2.06, -0.32), 0.12, 0.74, _paint("c8502e"), Vector3(0, 0, 90))
	for x in [-0.62, -0.2]:
		_box(_body, Vector3(x, 1.67, 0.16), Vector3(0.035, 0.53, 0.72), _paint("e2bd78"))
	return car


func _people() -> void:
	_pair = Node3D.new()
	_pair.position = Vector3(_path(8.2) + 0.1, 0.03, 8.2)
	_set.add_child(_pair)
	var picture: Texture2D = load(BACKS)
	var figure := _figure(_pair, BACKS, Rect2(Vector2.ZERO, picture.get_size()), 1.86 / 875.0 * picture.get_width())
	figure.position.y = figure.mesh.size.y / 2.0 - 0.02
	figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## A piece of a painting, standing up in the set, so many metres wide.
func _figure(parent: Node3D, path: String, part: Rect2, wide: float) -> MeshInstance3D:
	var picture: Texture2D = load(path)
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, wide * part.size.y / part.size.x)
	var paint := ShaderMaterial.new()
	paint.shader = load(FIGURE)
	paint.set_shader_parameter("picture", picture)
	var whole := picture.get_size()
	paint.set_shader_parameter("part", Vector4(part.position.x / whole.x, part.position.y / whole.y, part.size.x / whole.x, part.size.y / whole.y))
	return _add(parent, quad, paint)
