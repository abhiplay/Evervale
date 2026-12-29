class_name LibraryRoom
extends "res://scripts/exterior_home.gd"
## One room of the Evervale Library (scenes/Library*.tscn): its painted picture, with everything else from its entry in
## data/library.json, by room_id. Collision comes from the room's walk mask (WalkMask), drawn from the shapes in the data
## by scripts/gen_library_masks.py. Furniture is drawn over the picture and sorted with Amelia by its base line, so she
## walks behind it; the globe in the main hall turns. Doors are exits; an exit with "requires" stays shut until its
## world_state flag is set, and a room with an "unlocked" variant (the right wing's gate) shows its open picture and mask
## once that flag is set. Notes are things to look at: closed doorways to rooms not built yet, and the locked gate.
## Reception's front door is the gate back to the town map.

const DATA_PATH := "res://data/library.json"

## The room this scene is, by its id in data/library.json. Set in the scene file.
@export var room_id := ""
var room: Dictionary = {}
## True when the room's unlock flag is set and it shows its unlocked picture and mask.
var unlocked := false


func _ready() -> void:
	_configure()
	super()
	_add_furniture()
	_add_notes()


func _configure() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	room = data.rooms[room_id]
	var variant = room.get("unlocked")
	unlocked = variant != null and SaveSystem.state.world_state.get(variant.flag, false) == true
	PICTURE_PATH = variant.picture if unlocked else room.picture
	IMAGE_SIZE = Vector2(room.size[0], room.size[1])
	PLAYER_SCALE = PlayerCharacter.scale_for(room.person_height) if room.has("person_height") else PlayerCharacter.WHOLE_PICTURE
	SPAWNS = {}
	for spawn_name in room.spawns:
		var point: Array = room.spawns[spawn_name]
		SPAWNS[spawn_name] = Vector2(point[0], point[1])
	SPAWN_DEFAULT = SPAWNS.values()[0]
	EXITS = []
	for exit in room.exits:
		var r: Array = exit.rect
		var entry := {"rect": Rect2(r[0], r[1], r[2], r[3]), "scene": exit.scene, "spawn": exit.spawn}
		if exit.has("requires"):
			entry["requires"] = exit.requires
		EXITS.append(entry)
	var gate = room.get("gate")
	GATE_RECT = Rect2(gate[0], gate[1], gate[2], gate[3]) if gate != null else Rect2()
	OCCLUDERS = []
	for r in room.get("occluders", []):
		OCCLUDERS.append(Rect2(r[0], r[1], r[2], r[3]))
	HAS_DOOR = false
	DEPTH_SORTED = true
	MAP_PLACE = "library"
	SCENE_ID = room_id


## The room's walk mask: the unlocked one once its flag is set.
func mask_path() -> String:
	return room.unlocked.mask if unlocked else room.mask


func _build_collisions() -> void:
	WalkMask.apply(self, mask_path())


## Each piece of furniture sits with its foot on its base line, sorted with Amelia: she is behind it when her feet are
## above that line. A piece with frames turns through them (the globe).
func _add_furniture() -> void:
	for piece in room.get("furniture", []):
		var sprite := Sprite2D.new()
		sprite.texture = load(piece.image)
		sprite.centered = false
		var height: float = piece.base - piece.pos[1]
		sprite.position = Vector2(piece.pos[0], piece.base)
		sprite.offset = Vector2(0, -height)
		if piece.has("frames"):
			sprite.hframes = piece.frames[0]
			sprite.vframes = piece.frames[1]
			var count: int = piece.frames[0] * piece.frames[1]
			var turn := sprite.create_tween().set_loops()
			turn.tween_method(func(f: float): sprite.frame = int(f) % count, 0.0, float(count), count / float(piece.fps))
		add_figure(sprite)


## Things to look at: each says its lines. A note with "unless" goes once that flag is set (the gate, once it is open).
func _add_notes() -> void:
	for note in room.get("notes", []):
		if note.has("unless") and SaveSystem.state.world_state.get(note.unless, false) == true:
			continue
		interactables.append({"id": note.id, "pos": Vector2(note.pos[0], note.pos[1]), "label": note.label, "lines": note.lines})
