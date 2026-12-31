extends RefCounted
## What Oliver has caught, and what it is worth (no class_name; load it by path). Everything is kept in world_state "fishing":
## {"caught": {fish id: {"count", "best"}}, "fame", "misses", "wager", "wager_day", "wagers_won"}; the fish themselves are in data/fish.json.
## "wanted" fish are those a side quest asks for; a wager is a fish Walter asks for once that quest is over, a new one each day.

const DATA := "res://data/fish.json"
## Fame for a heavier one of a kind he already has, and for a wager won.
const RECORD_FAME := 3
const WAGER_FAME := 15
const WAGER_TRUST := 3
## The fish somebody is waiting for takes the bait this much more often, and more again after every other fish.
const WANTED_PULL := 2.5
const WANTED_PULL_MORE := 0.8
## After this many other fish, the one that comes is heavy enough.
const PATIENCE := 3

static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data


static func fish(id: String) -> Dictionary:
	for one in data().fish:
		if one.id == id:
			return one
	return {}


static func icon(id: String) -> String:
	return "res://assets/items/fish/%s.png" % id


## The record, made when it is first needed.
static func book() -> Dictionary:
	var world: Dictionary = SaveSystem.state.world_state
	if not world.has("fishing"):
		world["fishing"] = {"caught": {}, "fame": 0, "misses": 0}
	return world.fishing


static func has_rod() -> bool:
	return int(SaveSystem.state.inventory.get("walter_rod", 0)) > 0


static func fame() -> int:
	return int(SaveSystem.state.world_state.get("fishing", {}).get("fame", 0))


static func rank(points := -1) -> String:
	var name := ""
	for step in data().ranks:
		if (fame() if points < 0 else points) >= int(step[0]):
			name = step[1]
	return name


static func kilos(weight: float) -> String:
	return "%.2f kg" % weight


# ---------------------------------------------------------------- who is waiting for which fish

## The fish asked for in this water now: [{"fish", "min", "flag" or "wager"}].
static func wanted(water := "") -> Array:
	var out: Array = []
	for entry in data().wanted:
		if MissionTracker.active_side().has(entry.quest) and not MissionTracker.condition_met("flag:" + entry.flag) and ScenePeople.holds(entry.get("if", [])):
			out.append(entry)
	var bet := wager()
	if not bet.is_empty() and not book().wager.get("done", false):
		out.append(bet)
	return out.filter(func(entry): return water == "" or fish(entry.fish).water == water)


static func wager() -> Dictionary:
	var now: Dictionary = book().get("wager", {})
	for entry in data().wagers:
		if entry.id == now.get("id", ""):
			return entry
	return {}


## What Walter has to say about the wagers, once the quest is over: his words, or "" when there is nothing (one a day).
static func ask_walter() -> String:
	var log := book()
	var bet := wager()
	if not bet.is_empty():
		if not log.wager.get("done", false):
			return bet.ask if int(log.get("wager_day", 0)) != int(SaveSystem.state.day) else data().wager_wait[0]
		log["wagers_won"] = int(log.get("wagers_won", 0)) + 1
		log.erase("wager")
		log["wager_day"] = int(SaveSystem.state.day)
		SaveSystem.add_affinity(bet.who, WAGER_TRUST)
		add_fame(WAGER_FAME)
		SaveSystem.save_game()
		HudEvents.notification_requested.emit("Wager won: +%d fame" % WAGER_FAME)
		return data().wager_done[(int(log.wagers_won) - 1) % data().wager_done.size()]
	if int(log.get("wager_day", 0)) == int(SaveSystem.state.day):
		return ""
	var next: Dictionary = data().wagers[int(log.get("wagers_won", 0)) % data().wagers.size()]
	log["wager"] = {"id": next.id, "done": false}
	log["wager_day"] = int(SaveSystem.state.day)
	SaveSystem.save_game()
	return next.ask


# ---------------------------------------------------------------- a catch

## Which fish takes the bait. A longer cast (reach 0 to 1) finds more of the rare ones.
static func pick(water: String, reach: float, rng: RandomNumberGenerator) -> Dictionary:
	var asked := {}
	for entry in wanted(water):
		asked[entry.fish] = true
	var all: Array = []
	var total := 0.0
	for one in data().fish:
		if one.water != water or (one.has("needs") and not MissionTracker.condition_met("flag:" + one.needs)):
			continue
		var share := float(one.chance) * (lerpf(0.5, 1.8, reach) if float(one.chance) < 15.0 else 1.0)
		if asked.has(one.id):
			share = maxf(share, 8.0) * (WANTED_PULL + WANTED_PULL_MORE * float(book().get("misses", 0)))
		total += share
		all.append([one, total])
	var at := rng.randf() * total
	for entry in all:
		if at <= entry[1]:
			return entry[0]
	return all.back()[0]


## A weight for this one: most are small, a few are very large. In grams' worth of steps, so what is shown is what is kept.
static func weigh(one: Dictionary, rng: RandomNumberGenerator) -> float:
	var least := float(one.min)
	if int(book().get("misses", 0)) >= PATIENCE:
		for entry in wanted(one.water):
			if entry.fish == one.id:
				least = maxf(least, float(entry.min))
	return snappedf(lerpf(least, float(one.max), pow(rng.randf(), 1.8)), 0.01)


## Writes a catch down and saves. Returns {"first", "record", "fame", "rank" (a new one, or ""), "wanted" (the entry it answers, or {})}.
static func record(id: String, weight: float) -> Dictionary:
	var one := fish(id)
	var log := book()
	var had: Dictionary = log.caught.get(id, {})
	var first := had.is_empty()
	var best := float(had.get("best", 0.0))
	log.caught[id] = {"count": int(had.get("count", 0)) + 1, "best": maxf(best, weight)}
	var size := (weight - float(one.min)) / (float(one.max) - float(one.min))
	var points := roundi(float(one.fame) * (0.7 + 0.8 * size)) + (int(one.fame) if first else 0) + (RECORD_FAME if not first and weight > best else 0)
	var answers := {}
	for entry in wanted(one.water):
		if entry.fish == id and weight >= float(entry.min):
			answers = entry
			if entry.has("flag"):
				SaveSystem.state.world_state[entry.flag] = true
			else:
				log.wager["done"] = true
			break
	log["misses"] = 0 if not answers.is_empty() or wanted(one.water).is_empty() else int(log.get("misses", 0)) + 1
	var before := rank()
	add_fame(points)
	SaveSystem.save_game()
	return {"first": first, "record": not first and weight > best, "fame": points, "rank": rank() if rank() != before else "", "wanted": answers}


static func add_fame(points: int) -> void:
	book()["fame"] = fame() + points
