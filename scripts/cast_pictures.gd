extends Node
## Keeps the walking pictures of Oliver and Amelia in memory from the title on. Every place shows them, and reading them from the disk again
## was most of the wait at every door. They are read in the background while the title is up. No class_name; use ready_in().

const NAME := "CastPictures"
const ANIMATIONS := ["res://data/oliver_animations.json", "res://data/character_animations.json"]

var _wanted: Array[String] = []
var _all := 0
## The pictures, held so that they stay loaded.
var _held := {}


## Starts reading, once for the whole run.
static func ready_in(tree: SceneTree) -> Node:
	var there := tree.root.get_node_or_null(NAME)
	if there == null:
		there = new()
		tree.root.add_child.call_deferred(there)
	return there


## How much of it has been read, from 0 to 1.
func share() -> float:
	return 1.0 if _all == 0 else _held.size() / float(_all)


func _init() -> void:
	name = NAME
	process_mode = Node.PROCESS_MODE_ALWAYS
	for data in ANIMATIONS:
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(data))
		for anim in parsed.get("animations", []):
			for key in ["file", "idle_file"]:
				var path: String = anim.get(key, "")
				if path != "" and not _wanted.has(path) and ResourceLoader.exists(path):
					_wanted.append(path)
	_all = _wanted.size()


func _ready() -> void:
	for path in _wanted:
		ResourceLoader.load_threaded_request(path)


func _process(_delta: float) -> void:
	for path in _wanted.duplicate():
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_wanted.erase(path)
		var picture := ResourceLoader.load_threaded_get(path)
		if picture == null:
			_all -= 1 # it is read again, and reported, when a scene asks for it
		else:
			_held[path] = picture
	if _wanted.is_empty():
		set_process(false)
