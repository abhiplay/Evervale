extends "res://scripts/coast_scene.gd"
## The Farm, seen from above, entered from the town map's Farm place: the paved path comes in at the left to the yard of the red barn, with
## the wheat field, the well, the hen house and the vegetable patch. Samuel Carter stands in the yard (data/people.json), his cow
## by the trough and his hens about the yard (farm_animals.gd).


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/farm.png"
	COLLISION_DATA = "res://data/farm_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(130)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(58, 472)
	SPAWN_FROM_MAP = Vector2(58, 472)
	SPAWNS = {
		"from_map": Vector2(58, 472),
	}
	GATE_RECT = Rect2(-20, 420, 44, 100)
	TALL = [
		{"name": "Lantern", "outline": [
			Vector2(348, 298), Vector2(358, 284), Vector2(376, 284), Vector2(378, 298), Vector2(414, 296), Vector2(416, 306),
			Vector2(408, 318), Vector2(425, 340), Vector2(415, 372), Vector2(405, 375), Vector2(390, 365), Vector2(386, 340),
			Vector2(400, 318), Vector2(376, 325), Vector2(376, 400), Vector2(380, 445), Vector2(355, 447), Vector2(358, 400),
			Vector2(358, 312), Vector2(348, 310),
		]},
		{"name": "Well", "outline": [
			Vector2(600, 398), Vector2(620, 370), Vector2(715, 352), Vector2(741, 400), Vector2(722, 408), Vector2(722, 430),
			Vector2(732, 465), Vector2(736, 520), Vector2(705, 545), Vector2(670, 548), Vector2(625, 540), Vector2(606, 515),
			Vector2(612, 470), Vector2(622, 455), Vector2(620, 415),
		]},
		{"name": "HayCart", "sort": [Vector2(830, 465), Vector2(890, 427), Vector2(1026, 412)], "outline": [
			Vector2(880, 392), Vector2(960, 362), Vector2(972, 362), Vector2(1026, 384), Vector2(1024, 418), Vector2(1012, 420),
			Vector2(1013, 455), Vector2(995, 475), Vector2(975, 472), Vector2(960, 455), Vector2(938, 458), Vector2(868, 492),
			Vector2(863, 484), Vector2(925, 452), Vector2(895, 440), Vector2(836, 473), Vector2(831, 464), Vector2(885, 435),
			Vector2(880, 425),
		]},
		{"name": "Churns", "sort": [Vector2(990, 572), Vector2(1010, 556), Vector2(1090, 560), Vector2(1136, 584)], "outline": [
			Vector2(1000, 518), Vector2(1024, 518), Vector2(1028, 504), Vector2(1056, 503), Vector2(1062, 520), Vector2(1062, 532),
			Vector2(1080, 530), Vector2(1088, 555), Vector2(1104, 562), Vector2(1135, 580), Vector2(1134, 610), Vector2(1101, 627),
			Vector2(1072, 612), Vector2(1060, 602), Vector2(1048, 590), Vector2(1030, 582), Vector2(1000, 590), Vector2(992, 575),
			Vector2(991, 540),
		]},
		{"name": "Trough", "outline": [
			Vector2(861, 594), Vector2(984, 594), Vector2(998, 625), Vector2(997, 655), Vector2(874, 657), Vector2(862, 625),
		]},
		{"name": "HenHouse", "outline": [
			Vector2(214, 592), Vector2(240, 560), Vector2(285, 530), Vector2(328, 560), Vector2(324, 590), Vector2(318, 610),
			Vector2(308, 625), Vector2(308, 658), Vector2(298, 658), Vector2(298, 640), Vector2(234, 640), Vector2(232, 662),
			Vector2(224, 660), Vector2(223, 605),
		]},
		{"name": "HenFence", "outline": [
			Vector2(324, 580), Vector2(364, 580), Vector2(366, 575), Vector2(374, 577), Vector2(374, 580), Vector2(426, 580),
			Vector2(426, 570), Vector2(438, 570), Vector2(438, 624), Vector2(432, 624), Vector2(430, 640), Vector2(374, 622),
			Vector2(324, 615),
		]},
	]
	LOOKS = [
		{"id": "barn", "pos": Vector2(590, 372), "lines": ["Shut for the night. Something in there is still chewing."]},
		{"id": "well", "pos": Vector2(670, 578), "lines": ["Cold, deep and clean. I can hear the bucket drip."]},
		{"id": "field_gate", "pos": Vector2(1152, 515), "lines": ["The scarecrow has a better jacket than I do."]},
		{"id": "hen_house", "pos": Vector2(472, 650), "lines": ["The door is open and nobody is home. They are all out in the yard."]},
		{"id": "pumpkins", "pos": Vector2(930, 692), "lines": ["That one is bigger than Coco. She must never know."]},
	]
	HAS_DOOR = false
	MAP_PLACE = "farm"
	SCENE_ID = "farm"


func _ready() -> void:
	super()
	load("res://scripts/farm_animals.gd").add_to(self)
