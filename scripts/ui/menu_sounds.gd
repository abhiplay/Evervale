extends Node
## The sounds of the menus (autoloaded as MenuSounds): a tap for every button, a softer one when the choice moves, a page for a screen
## that opens or closes, two bells for a save, a thing picked up (SaveSystem.add_item), a puzzle's
## answer and a mission that is done (scene_sounds.gd). It finds the buttons and sliders by itself as they come into the game, so a
## new menu needs nothing. What is not a button says so through HudEvents.menu_sound. The sounds: tools/make_sounds.mjs;
## pickup.wav is a downloaded sound.

const SOUND := "res://assets/audio/ui/%s.wav"
const BUS := &"Sound"
## The sounds, the most important first: of those asked for at one time only the first is heard.
const ORDER := ["complete", "solved", "pickup", "wrong", "save", "open", "close", "back", "click", "move", "tick"]
## After any sound the light ones wait this long: a screen that opens moves the choice to its first button by itself.
const REST := 0.12
const LIGHT := ["move", "tick"]
## A pickup this soon after a scene opens is a save being put right (the _heal functions), not something he takes: it is silent.
const SETTLE := 0.5

## The last one played, and how many there have been (for the tests).
var last := ""
var count := 0
var _wanted := ""
var _rest := 0.0
var _scene_id := 0
var _settled := 0.0
var _screen_open := false
## A player for each sound, so that one does not cut another off.
var _players := {}
var _events: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in ORDER:
		var player := AudioStreamPlayer.new()
		player.name = "Sound_" + id
		player.stream = load(SOUND % id)
		player.bus = BUS
		player.max_polyphony = 3
		add_child(player)
		_players[id] = player
	_events = get_node("/root/HudEvents")
	_events.menu_sound.connect(ask)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		if node.pressed.is_connected(ask):
			return # it was moved to another place in the tree
		node.pressed.connect(ask.bind("click"))
		node.focus_entered.connect(_moved_to.bind(node))
		node.mouse_entered.connect(_moved_to.bind(node))
	elif node is Slider and not node.value_changed.is_connected(_slid):
		node.value_changed.connect(_slid)


func _moved_to(button: BaseButton) -> void:
	if not button.disabled and button.is_visible_in_tree():
		ask("move")


func _slid(_value: float) -> void:
	ask("tick")


func ask(id: String) -> void:
	if id == "pickup" and (_settled < SETTLE or _scene_now() != _scene_id):
		return
	if _wanted == "" or ORDER.find(id) < ORDER.find(_wanted):
		_wanted = id


func _scene_now() -> int:
	var scene := get_tree().current_scene
	return scene.get_instance_id() if scene != null else 0


func _process(delta: float) -> void:
	if _scene_now() != _scene_id:
		_scene_id = _scene_now()
		_settled = 0.0
	else:
		_settled += delta
	if _events.screen_open != _screen_open:
		_screen_open = _events.screen_open
		ask("open" if _screen_open else "close")
	_rest = maxf(_rest - delta, 0.0)
	if _wanted == "":
		return
	var id := _wanted
	_wanted = ""
	if id in LIGHT and _rest > 0.0:
		return
	_rest = REST
	last = id
	count += 1
	_players[id].play()
