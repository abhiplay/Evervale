extends Node
## The channel between the game and the HUD. Gameplay says what changed: a new place, an objective, an
## interaction, an item, a notice. The HUD shows it. Nothing here holds state: the save and the game's own
## systems keep that. Autoloaded as HudEvents.

signal location_changed(location_name: String, chapter_name: String)
signal objective_changed(title: String, description: String, complete: bool)
signal objective_cleared
## The places to look at while a house objective is on: each with its label, and whether it has been seen. Empty when none.
signal places_changed(places: Array)
signal interaction_changed(text: String)
signal inventory_changed
signal notification_requested(text: String)
signal screen_requested(screen_id: String)
signal item_open_requested(item_id: String)
signal item_opened(item_id: String)
signal item_view_requested(item_id: String)
## An evidence record (a clue or a photograph) was discovered, examined or advanced (SaveSystem.discover_evidence).
signal evidence_changed(evidence_id: String)
## Asks the HUD to open the photo viewer on a discovered photograph (an id in data/evidence.json).
signal photo_view_requested(photo_id: String)
## A talk box opened (true) or closed (false). The HUD hides the quick slots while one is on screen.
signal dialogue_changed(is_open: bool)
## Asks the HUD to open the symbol puzzle screen for a puzzle id in data/puzzles.json (EV-PZ-001).
signal puzzle_requested(puzzle_id: String)
## A menu sound for what is not a button's press (MenuSounds): "back", "save".
signal menu_sound(id: String)

## True while a screen (the inventory) is open. Gameplay then takes no movement and no E.
var screen_open := false
## True while a conversation is on the full-screen stage (SceneDialogue, DialogueStage). The HUD steps aside then.
var dialogue_stage := false


## The walking pace the player chose (Settings, Gameplay): one multiplier that every place the player walks reads. Each entry is
## [id, label, multiplier]. Normal is exactly the speed the game was made at. The pause menu sets and keeps the choice.
const WALK_SPEEDS := [["normal", "Normal", 1.0], ["fast", "Fast", 1.6], ["sonic", "Sonic", 2.8]]
var walk_speed := "normal"


## The player's walking speed multiplier: 1.0, 1.6 or 2.8.
func walk_multiplier() -> float:
	for entry in WALK_SPEEDS:
		if entry[0] == walk_speed:
			return entry[2]
	return 1.0


## Chooses the walking pace by id ("normal", "fast", "sonic"); an unknown id means Normal. Returns the id now in use.
func set_walk_speed(id: String) -> String:
	walk_speed = "normal"
	for entry in WALK_SPEEDS:
		if entry[0] == id:
			walk_speed = id
	return walk_speed
