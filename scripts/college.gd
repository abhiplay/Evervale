extends "res://scripts/coast_scene.gd"
## Evervale College, seen from above, entered from the town map's College place: the courtyard under the clock tower. The gate at the
## bottom goes back to the map. The big door is shut until the professor keeps out of their way: then it is the way up to his study (silas_study.gd).

const STUDY := "res://scenes/SilasStudy.tscn"


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/college.png"
	COLLISION_DATA = "res://data/college_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(800, 850)
	SPAWN_FROM_MAP = Vector2(800, 850)
	SPAWNS = {
		"from_map": Vector2(800, 850),
		"from_garden": Vector2(1515, 658),
		"from_study": Vector2(810, 400),
	}
	EXITS = [
		{"rect": Rect2(1576, 600, 44, 110), "scene": "res://scenes/SchoolGarden.tscn", "spawn": "from_college"}, # along the dirt path, past the bicycle
	]
	GATE_RECT = Rect2(660, 880, 280, 40)
	TALL = [
		{"name": "PillarLeft", "outline": [
			Vector2(630, 635), Vector2(651, 660), Vector2(645, 692), Vector2(658, 697), Vector2(661, 706), Vector2(658, 740),
			Vector2(658, 848), Vector2(601, 846), Vector2(601, 740), Vector2(599, 706), Vector2(603, 697), Vector2(616, 692),
			Vector2(607, 660),
		]},
		{"name": "PillarRight", "outline": [
			Vector2(961, 635), Vector2(982, 660), Vector2(975, 692), Vector2(986, 697), Vector2(990, 706), Vector2(988, 740),
			Vector2(990, 848), Vector2(931, 846), Vector2(932, 740), Vector2(930, 706), Vector2(933, 697), Vector2(947, 692),
			Vector2(938, 660),
		]},
		{"name": "LampLeft", "outline": [
			Vector2(363, 350), Vector2(386, 374), Vector2(379, 408), Vector2(371, 418), Vector2(373, 470), Vector2(379, 500),
			Vector2(386, 520), Vector2(376, 528), Vector2(350, 528), Vector2(344, 520), Vector2(351, 500), Vector2(355, 470),
			Vector2(357, 418), Vector2(348, 408), Vector2(341, 374),
		]},
		{"name": "LampRight", "outline": [
			Vector2(1262, 343), Vector2(1286, 370), Vector2(1278, 405), Vector2(1269, 415), Vector2(1270, 470), Vector2(1276, 500),
			Vector2(1283, 520), Vector2(1274, 528), Vector2(1248, 528), Vector2(1241, 520), Vector2(1248, 500), Vector2(1253, 470),
			Vector2(1255, 415), Vector2(1246, 405), Vector2(1241, 370),
		]},
		{"name": "BenchBooks", "sort": 592.0, "outline": [
			Vector2(410, 540), Vector2(536, 519), Vector2(543, 524), Vector2(545, 547), Vector2(561, 560), Vector2(564, 606),
			Vector2(552, 607), Vector2(545, 596), Vector2(442, 612), Vector2(443, 626), Vector2(432, 625), Vector2(416, 606),
		]},
		{"name": "BenchRight", "sort": 596.0, "outline": [
			Vector2(1078, 522), Vector2(1208, 539), Vector2(1207, 606), Vector2(1192, 628), Vector2(1183, 628), Vector2(1180, 612),
			Vector2(1070, 598), Vector2(1058, 612), Vector2(1052, 608), Vector2(1053, 562), Vector2(1073, 548),
		]},
		{"name": "Sundial", "outline": [
			Vector2(766, 478), Vector2(797, 465), Vector2(828, 431), Vector2(832, 434), Vector2(822, 464), Vector2(850, 475),
			Vector2(853, 495), Vector2(836, 505), Vector2(842, 545), Vector2(842, 618), Vector2(778, 618), Vector2(778, 545),
			Vector2(787, 505), Vector2(768, 495),
		]},
	]
	LOOKS = [
		{"id": "door", "pos": Vector2(810, 394), "lines": ["Locked. Lessons are over for the day, by the look of the lamps."]},
		{"id": "noticeboard", "pos": Vector2(1128, 476), "lines": ["Choir practice, a lost umbrella, and a talk about lighthouses. The talk is crossed out."]},
		{"id": "sundial", "pos": Vector2(810, 640), "lines": ["The sundial and the clock do not agree. The clock looks surer of itself."]},
		{"id": "books", "pos": Vector2(490, 636), "lines": ["Three books on river plants, and a pressed leaf to mark the page."]},
		{"id": "bicycle", "pos": Vector2(1312, 590), "lines": ["No lock on it. That is the sort of town this is."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "college"
	SCENE_ID = "college"


func _do_action(action: String) -> void:
	if action == "study":
		_go_to(STUDY, "from_college")
	else:
		super(action)


## The door is a way in while the study is open, and a thing to look at while it is not.
func _update_nearby() -> void:
	var open: bool = load("res://scripts/silas_study.gd").is_open()
	for item in interactables:
		if item.id == "door" and item.has("action") != open:
			if open:
				item["action"] = "study"
				item["label"] = "Go up to the study"
			else:
				item.erase("action")
				item["label"] = "Look"
	super()
