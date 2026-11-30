## Player settings and controls. An autoload called "Settings".
##
## Creates every input action (keyboard and gamepad), the Music and SFX audio
## buses, and keeps volumes, display options and key bindings in
## user://settings.cfg, separate from the game save, so resetting progress
## keeps your settings.
extends Node

## Emitted when any setting changes, so screens can refresh.
signal changed

const PATH: String = "user://settings.cfg"

## Every action, its label for the settings screen, default keys and gamepad
## buttons. The first key is the one shown and rebound in Settings.
const ACTIONS: Array = [
	{"id": "move_up", "label": "Move forward", "keys": [KEY_W, KEY_UP], "pad": [JOY_BUTTON_DPAD_UP], "axis": [JOY_AXIS_LEFT_Y, -1.0]},
	{"id": "move_down", "label": "Move backward", "keys": [KEY_S, KEY_DOWN], "pad": [JOY_BUTTON_DPAD_DOWN], "axis": [JOY_AXIS_LEFT_Y, 1.0]},
	{"id": "move_left", "label": "Strafe left", "keys": [KEY_A, KEY_LEFT], "pad": [JOY_BUTTON_DPAD_LEFT], "axis": [JOY_AXIS_LEFT_X, -1.0]},
	{"id": "move_right", "label": "Strafe right", "keys": [KEY_D, KEY_RIGHT], "pad": [JOY_BUTTON_DPAD_RIGHT], "axis": [JOY_AXIS_LEFT_X, 1.0]},
	{"id": "sprint", "label": "Sprint", "keys": [KEY_SHIFT], "pad": [JOY_BUTTON_X], "axis": []},
	{"id": "chomp", "label": "Jump", "keys": [KEY_SPACE], "pad": [JOY_BUTTON_A], "axis": []},
	{"id": "interact", "label": "Place / Interact", "keys": [KEY_E], "pad": [JOY_BUTTON_B], "axis": []},
	{"id": "dismantle", "label": "Dismantle Building", "keys": [KEY_X], "pad": [], "axis": []},
	{"id": "carry_move", "label": "Carry / Throw Goat", "keys": [KEY_F], "pad": [JOY_BUTTON_RIGHT_STICK], "axis": []},
	{"id": "place_conveyor", "label": "Place Conveyor Belt", "keys": [KEY_C], "pad": [], "axis": []},
	{"id": "place_machine", "label": "Place / Cycle Building", "keys": [KEY_B], "pad": [], "axis": []},
	{"id": "barn", "label": "Open Farm Journal", "keys": [KEY_TAB, KEY_J], "pad": [JOY_BUTTON_BACK], "axis": []},
	{"id": "map_tablet", "label": "Hold Up 2D Map Tablet", "keys": [KEY_M, KEY_V], "pad": [JOY_BUTTON_RIGHT_SHOULDER], "axis": []},
	{"id": "whistle", "label": "Whistle for the herd", "keys": [KEY_Q], "pad": [JOY_BUTTON_Y], "axis": []},
	{"id": "pause", "label": "Pause / Settings", "keys": [KEY_ESCAPE], "pad": [JOY_BUTTON_START], "axis": []},
]

const EXTRA_ACTIONS: Array = [
	{"id": "hire_goat", "keys": [KEY_G]},
	{"id": "flag", "keys": [KEY_Z]},
	{"id": "follow_camera", "keys": [KEY_HOME]},
	{"id": "fast_forward", "keys": [KEY_BRACKETRIGHT]},
]

var music_volume: float = 0.4
var music_muted: bool = false
var sfx_volume: float = 0.8
var fullscreen: bool = false
var large_text: bool = false
var colorblind: bool = false
var manual_barf: bool = false
var follow_camera: bool = true
## action id -> physical keycode the player chose (only rebound actions).
var bindings: Dictionary = {}


func _ready() -> void:
	_create_audio_buses()
	_load()
	_create_actions()
	apply()


## Pushes every setting to the engine. Call after changing a value.
func apply() -> void:
	_set_bus_volume("Music", 0.0 if music_muted else music_volume)
	_set_bus_volume("SFX", sfx_volume)
	var want_mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != want_mode:
		DisplayServer.window_set_mode(want_mode)
	save()
	changed.emit()


func toggle_music() -> void:
	music_muted = not music_muted
	if not music_muted and music_volume <= 0.02:
		music_volume = 0.4
	apply()


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "music_muted", music_muted)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "large_text", large_text)
	config.set_value("display", "colorblind", colorblind)
	config.set_value("play", "manual_barf", manual_barf)
	config.set_value("play", "follow_camera", follow_camera)
	config.set_value("controls", "bindings", bindings)
	config.save(PATH)


## The key currently bound to an action, as text ("E", "Shift"...).
func key_name(action_id: String) -> String:
	for event in InputMap.action_get_events(action_id):
		if event is InputEventKey:
			var key_event: InputEventKey = event
			return OS.get_keycode_string(key_event.physical_keycode)
	return "-"


## Binds a new key to an action, replacing its main key. Movement actions
## keep the arrow keys as a backup.
func rebind(action_id: String, keycode: Key) -> void:
	bindings[action_id] = int(keycode)
	_rebuild_keys(action_id)
	apply()


func reset_bindings() -> void:
	bindings = {}
	for action: Dictionary in ACTIONS:
		_rebuild_keys(action["id"])
	apply()


func _create_actions() -> void:
	for action: Dictionary in ACTIONS:
		var id: String = action["id"]
		if not InputMap.has_action(id):
			InputMap.add_action(id, 0.3)
		for button: int in action["pad"]:
			var pad_event := InputEventJoypadButton.new()
			pad_event.button_index = button
			InputMap.action_add_event(id, pad_event)
		var axis: Array = action["axis"]
		if axis.size() == 2:
			var motion := InputEventJoypadMotion.new()
			motion.axis = axis[0]
			motion.axis_value = axis[1]
			InputMap.action_add_event(id, motion)
		_rebuild_keys(id)
	for extra: Dictionary in EXTRA_ACTIONS:
		var eid: String = extra["id"]
		if not InputMap.has_action(eid):
			InputMap.add_action(eid, 0.3)
		for keycode: int in extra["keys"]:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = keycode
			InputMap.action_add_event(eid, key_event)


func _rebuild_keys(action_id: String) -> void:
	for event in InputMap.action_get_events(action_id):
		if event is InputEventKey:
			InputMap.action_erase_event(action_id, event)
	var defaults: Array = []
	for action: Dictionary in ACTIONS:
		if action["id"] == action_id:
			defaults = action["keys"]
	var keys: Array = defaults.duplicate()
	if bindings.has(action_id):
		keys[0] = int(bindings[action_id])
	for keycode: int in keys:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = keycode
		InputMap.action_add_event(action_id, key_event)


func _create_audio_buses() -> void:
	for bus_name: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var index: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
			if bus_name == "Music":
				var lpf := AudioEffectLowPassFilter.new()
				lpf.cutoff_hz = 1600.0
				lpf.resonance = 0.35
				AudioServer.add_bus_effect(index, lpf)


func _set_bus_volume(bus_name: String, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, volume <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.001)))


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	music_volume = float(config.get_value("audio", "music", music_volume))
	music_muted = bool(config.get_value("audio", "music_muted", music_muted))
	sfx_volume = float(config.get_value("audio", "sfx", sfx_volume))
	fullscreen = bool(config.get_value("display", "fullscreen", fullscreen))
	large_text = bool(config.get_value("display", "large_text", large_text))
	colorblind = bool(config.get_value("display", "colorblind", colorblind))
	manual_barf = bool(config.get_value("play", "manual_barf", manual_barf))
	follow_camera = bool(config.get_value("play", "follow_camera", follow_camera))
	var saved_bindings: Variant = config.get_value("controls", "bindings", {})
	if typeof(saved_bindings) == TYPE_DICTIONARY:
		bindings = saved_bindings
		if int(bindings.get("map_tablet", 0)) == KEY_V:
			bindings.erase("map_tablet")
