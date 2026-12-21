extends Node
## The reward of A Name from the Past (EV-MQ-004). MissionTracker completes the mission and shows "Completed: A Name from the
## Past" itself; this node adds what it cannot: Amelia's trust (+10), granted once. name_from_past_rewarded is written first,
## so a reload, a skipped dialogue or a second visit never repeats it. It does nothing until the mission is complete, and it
## tolerates being in any scene (the completing flag may be set in the Town Square, the café or elsewhere: the reward then comes
## the next time this scene opens). Added to the Town Square with one line:
##   add_child(load("res://scripts/name_from_past.gd").new())

const MISSION := "EV-MQ-004"
const FLAG := "name_from_past_rewarded"
const REWARD_PERSON := "amelia_bennett"
const REWARD_AFFINITY := 10


func _ready() -> void:
	grant_reward()


func _physics_process(_delta: float) -> void:
	grant_reward()


## Grants the reward when the mission is complete and it has not been granted. Returns true when it was granted now.
func grant_reward() -> bool:
	var state: Dictionary = SaveSystem.state
	if not state.completed_missions.has(MISSION) or state.world_state.get(FLAG, false) == true:
		return false
	state.world_state[FLAG] = true
	SaveSystem.add_affinity(REWARD_PERSON, REWARD_AFFINITY)
	return true
