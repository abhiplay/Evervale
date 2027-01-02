extends "res://scripts/coast_scene.gd"
## South-east block of the lake: the footbridge over the stream, and the campfire place (see lake.gd).


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/lake_se.png"
	COLLISION_DATA = "res://data/lake_se_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(100)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(1335, 100)
	SPAWN_FROM_MAP = Vector2(1335, 100)
	SPAWNS = {
		"from_ne": Vector2(1335, 118),
		"from_sw": Vector2(75, 705),
		"from_camp": Vector2(1520, 490),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # no way to the map from here
	EXITS = [
		{"rect": Rect2(1230, -20, 220, 70), "scene": "res://scenes/Lake.tscn", "spawn": "from_se"},
		{"rect": Rect2(-20, 620, 44, 170), "scene": "res://scenes/LakeSW.tscn", "spawn": "from_se"},
		{"rect": Rect2(1576, 420, 44, 100), "scene": "res://scenes/Campground.tscn", "spawn": "from_lake"}, # along the path past the campfire
	]
	LOOKS = [
		{"id": "camp_path", "pos": Vector2(1440, 500), "lines": ["A path between the bushes. Wood smoke, that way."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "lake"
	SCENE_ID = "lake_se"
