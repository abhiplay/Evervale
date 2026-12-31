extends "res://scripts/coast_scene.gd"
## South-west block of the lake: the fishing cove (see lake.gd).


func _init() -> void:
	PICTURE_PATH = "res://assets/environments/lake_sw.png"
	COLLISION_DATA = "res://data/lake_sw_collision.json"
	IMAGE_SIZE = Vector2(1600, 900)
	PLAYER_SCALE = PlayerCharacter.scale_for(100)
	PLAYER_SPEED = 170.0
	SPAWN_DEFAULT = Vector2(172, 100)
	SPAWN_FROM_MAP = Vector2(172, 100)
	SPAWNS = {
		"from_nw": Vector2(172, 100),
		"from_se": Vector2(1525, 712),
	}
	GATE_RECT = Rect2(0, 0, 0, 0) # no way to the map from here
	EXITS = [
		{"rect": Rect2(100, -20, 200, 70), "scene": "res://scenes/LakeNW.tscn", "spawn": "from_sw"},
		{"rect": Rect2(1576, 620, 44, 170), "scene": "res://scenes/LakeSE.tscn", "spawn": "from_sw"},
	]
	HAS_DOOR = false
	MAP_PLACE = "lake"
	SCENE_ID = "lake_sw"


## Walter Brooks sits at the end of the bench and fishes (Angler). ScenePeople (data/people.json) makes him someone to talk to.
const BENCH_SEAT := Vector2(760, 509)


func _ready() -> void:
	super()
	var walter := Angler.new()
	walter.name = "Person_walter_brooks"
	walter.position = BENCH_SEAT
	walter.figure_scale = PLAYER_SCALE * Angler.FIGURE_SCALE
	add_figure(walter)


## What he says about a wager this time (scripts/fishing_log.gd).
var _wager := ""


func _wager_words() -> String:
	_wager = load("res://scripts/fishing_log.gd").ask_walter()
	return _wager


## His talk goes back and forth between him and Oliver the first time; after that he has a few words of his own, in turn.
func _do_action(action: String) -> void:
	if action != "talk_walter" or scripted:
		super(action)
		return
	var item: Dictionary = nearby
	var world: Dictionary = SaveSystem.state.world_state
	var words: Array = item.talk
	if world.get(item.flag, false) == true and world.get("charlie_boat_found", false) == true and not world.get("walter_boat_told", false):
		words = item.talk_boat # the toy boat Charlie dug up (scripts/charlie_quest.gd), once
		world["walter_boat_told"] = true
	elif world.get("fishing_done", false) == true and _wager_words() != "":
		words = [{"speaker": "Walter", "emotion": "smile", "text": _wager}]
	elif world.get(item.flag, false) == true:
		var turn := int(world.get("walter_turn", 0))
		words = [item.talk_again[turn % item.talk_again.size()]]
		world["walter_turn"] = turn + 1
	scripted = true
	scene_dialogue.conversation(words.map(func(line): return [line.speaker]))
	for line in words:
		await scene_dialogue.say(line.speaker, [line])
	scripted = false
	ScenePeople.talked_to(item)
	SaveSystem.save_game()
