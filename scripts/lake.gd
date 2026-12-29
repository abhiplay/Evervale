extends "res://scripts/coast_scene.gd"
## North-east block of the lake: the way in from the town map's Lake place, and the pier. The paved path at the right goes back
## to the map. The lake is four blocks (lake.gd, lake_nw.gd, lake_sw.gd, lake_se.gd) joined by the path that runs round it.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/lake_ne.png"
	COLLISION_DATA = "res://data/lake_ne_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(100)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(1525, 540)
	SPAWN_FROM_MAP = Vector2(1525, 540)
	SPAWNS = {
		"from_map": Vector2(1525, 540),
		"from_nw": Vector2(75, 143),
		"from_se": Vector2(1342, 835),
	}
	GATE_RECT = Rect2(1576, 470, 44, 110)
	EXITS = [
		{"rect": Rect2(-20, 60, 44, 170), "scene": "res://scenes/LakeNW.tscn", "spawn": "from_ne"},
		{"rect": Rect2(1230, 876, 220, 44), "scene": "res://scenes/LakeSE.tscn", "spawn": "from_ne"},
	]
	TALL = [
		{"name": "Lamp", "outline": [
			Vector2(1004, 408), Vector2(1024, 430), Vector2(1020, 460), Vector2(1010, 480), Vector2(1010, 515), Vector2(1020, 542),
			Vector2(986, 542), Vector2(997, 515), Vector2(997, 480), Vector2(988, 460), Vector2(983, 430),
		]},
	]
	# The posts along the near side of the pier stand in front of him.
	for x in [443, 543, 647, 747, 846, 947]:
		TALL.append({"name": "Post%d" % x, "outline": [Vector2(x - 10, 553), Vector2(x, 549), Vector2(x + 10, 553), Vector2(x + 10, 592), Vector2(x - 10, 592)]})
	HAS_DOOR = false
	MAP_PLACE = "lake"
	SCENE_ID = "lake"
