class_name LighthouseFront
extends "res://scripts/coast_scene.gd"
## The lighthouse headland, seen from above, entered from the town map's Lighthouse place. As on the map, the road is to the
## south, the sea to the north and east, and the beach to the west. The path from the gate at the bottom forks: right to the tower
## on the cliff, left down the steps to a cove, whose sand runs on to the Beach. The gate goes back to the map.


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/lighthouse_front.png"
	COLLISION_DATA = "res://data/lighthouse_front_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(84)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(757, 850)
	SPAWN_FROM_MAP = Vector2(757, 850)
	SPAWNS = {
		"from_map": Vector2(757, 850),
		"from_beach": Vector2(62, 362),
	}
	GATE_RECT = Rect2(690, 880, 140, 40)
	EXITS = [
		{"rect": Rect2(-20, 330, 44, 120), "scene": "res://scenes/Beach.tscn", "spawn": "from_lighthouse"},
	]
	TALL = [
		{"name": "Tower", "sort": 430.0, "outline": [
			Vector2(1107, 148), Vector2(1160, 160), Vector2(1200, 195), Vector2(1222, 250), Vector2(1220, 310), Vector2(1200, 350),
			Vector2(1212, 400), Vector2(1208, 450), Vector2(1185, 495), Vector2(1142, 515), Vector2(1020, 515), Vector2(985, 480),
			Vector2(966, 430), Vector2(970, 380), Vector2(988, 330), Vector2(980, 280), Vector2(988, 220), Vector2(1020, 180),
			Vector2(1060, 158),
		]},
	]
	HAS_DOOR = false
	MAP_PLACE = "lighthouse"
	SCENE_ID = "lighthouse_front"
