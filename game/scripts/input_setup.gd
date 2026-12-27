extends Node
## Registers the keyboard and gamepad controls in one readable place.

const KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE, KEY_W, KEY_UP],
	"attack": [KEY_J, KEY_X],
	"interact": [KEY_E],
	"eat": [KEY_1],
	"drink": [KEY_2],
	"walk_left": [KEY_A, KEY_LEFT],
	"walk_right": [KEY_D, KEY_RIGHT],
	"walk_forward": [KEY_W, KEY_UP],
	"walk_back": [KEY_S, KEY_DOWN],
	"walk_slow": [KEY_SHIFT],
	"dodge": [KEY_SPACE],
	"map": [KEY_TAB],
	"point": [],
}
## The left button is its own action because the 3D game decides what to do from the place clicked.
const MOUSE := {
	"point": MOUSE_BUTTON_LEFT,
	"interact": MOUSE_BUTTON_RIGHT,
}
const BUTTONS := {
	"move_left": JOY_BUTTON_DPAD_LEFT,
	"move_right": JOY_BUTTON_DPAD_RIGHT,
	"jump": JOY_BUTTON_A,
	"attack": JOY_BUTTON_X,
	"interact": JOY_BUTTON_Y,
	"eat": JOY_BUTTON_DPAD_UP,
	"drink": JOY_BUTTON_DPAD_DOWN,
	"dodge": JOY_BUTTON_A,
	"map": JOY_BUTTON_BACK,
}
## The 3D game walks with the left stick, which allows any direction and speed.
const STICK := {
	"walk_left": [JOY_AXIS_LEFT_X, -1.0],
	"walk_right": [JOY_AXIS_LEFT_X, 1.0],
	"walk_forward": [JOY_AXIS_LEFT_Y, -1.0],
	"walk_back": [JOY_AXIS_LEFT_Y, 1.0],
}


func _enter_tree() -> void:
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for key: Key in KEYS[action]:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = key
			InputMap.action_add_event(action, key_event)
		if MOUSE.has(action):
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE[action]
			InputMap.action_add_event(action, click)
		if BUTTONS.has(action):
			var button_event := InputEventJoypadButton.new()
			button_event.button_index = BUTTONS[action]
			InputMap.action_add_event(action, button_event)
		if STICK.has(action):
			var stick_event := InputEventJoypadMotion.new()
			stick_event.axis = STICK[action][0]
			stick_event.axis_value = STICK[action][1]
			InputMap.action_add_event(action, stick_event)
