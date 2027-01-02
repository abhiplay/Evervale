class_name NameTags
extends Node2D
## The names of the people of a scene, each over its head, shown while Oliver is near and it is quiet (no dialogue, scripted scene or
## open screen: a dialogue shows the speaker's name itself). Names come from data/people.json ("name"); a walking companion is known
## by her walk sheets. Someone whose name is not known yet is simply not listed here. ScenePeople adds one to every scene.

## How near Oliver must be, in pixels on the screen (at 960 x 540).
const NEAR := 150.0
const FONT_SIZE := 15
## The gap between the head and the name, on the screen.
const GAP := 6.0
## How far above a head the name reaches, on the screen: a mark over somebody goes higher than this.
const ROOM := 30.0
const COMPANIONS := {
	"res://data/character_animations.json": "Amelia",
	"res://data/evelyn_animations.json": "Evelyn",
	"res://data/oliver_animations.json": "Oliver",
}

var _host: Node2D
## Figure (Node2D) -> {label, height}: height is how far above its feet the head ends, in picture pixels.
var tags := {}


func _init(host: Node2D) -> void:
	_host = host
	name = "NameTags"
	# Over the furniture, the people and the light of the scene.
	z_index = 60


## Gives a figure its name, height picture pixels above its feet.
func add_name(figure: Node2D, text: String, height: float) -> void:
	if text == "" or tags.has(figure):
		return
	var label := UiKit.label(FONT_SIZE)
	label.text = text
	label.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.05, 0.9))
	label.add_theme_constant_override("outline_size", 5)
	label.modulate.a = 0.0
	label.visible = false
	add_child(label)
	tags[figure] = {"label": label, "height": height}


func _process(delta: float) -> void:
	_find_companions()
	# One screen pixel in picture pixels: the words keep their size however near the view is.
	var pixel: float = 1.0 / maxf(_host.camera.zoom.y, 0.001)
	var quiet: bool = not (_host.scripted or _host.transitioning or _host.scene_dialogue.is_open or HudEvents.screen_open)
	var near := []
	for figure in tags.keys():
		if not is_instance_valid(figure):
			tags[figure].label.queue_free()
			tags.erase(figure)
			continue
		near.append([figure.global_position.distance_to(_host.player.global_position) / pixel, figure])
	near.sort_custom(func(a, b): return a[0] < b[0])
	var taken: Array[Rect2] = []
	for entry in near:
		var label: Label = tags[entry[1]].label
		var size := label.get_minimum_size() * pixel
		label.scale = Vector2.ONE * pixel
		label.position = to_local(entry[1].global_position) - Vector2(size.x / 2.0, tags[entry[1]].height + GAP * pixel + size.y)
		var rect := Rect2(label.position, size)
		# Two people close together: only the nearer one's name, so the words never lie over each other.
		var shown: bool = quiet and entry[0] < NEAR and entry[1].is_visible_in_tree() and not taken.any(func(r): return r.intersects(rect))
		if shown:
			taken.append(rect)
		label.modulate.a = move_toward(label.modulate.a, 1.0 if shown else 0.0, delta * 6.0)
		label.visible = label.modulate.a > 0.0


## A companion joins and leaves a scene as the story goes, so they are looked for as they come.
func _find_companions() -> void:
	for figure in get_tree().get_nodes_in_group("figures"):
		if tags.has(figure) or not _host.is_ancestor_of(figure):
			continue
		var sprite := figure.get_node_or_null("Walker") as CharacterSprite
		if sprite != null and COMPANIONS.has(sprite.animations_path):
			add_name(figure, COMPANIONS[sprite.animations_path], CharacterSprite.FIGURE_HEIGHT * sprite.character_scale)
