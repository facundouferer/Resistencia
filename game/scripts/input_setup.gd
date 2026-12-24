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
}
const BUTTONS := {
	"move_left": JOY_BUTTON_DPAD_LEFT,
	"move_right": JOY_BUTTON_DPAD_RIGHT,
	"jump": JOY_BUTTON_A,
	"attack": JOY_BUTTON_X,
	"interact": JOY_BUTTON_Y,
	"eat": JOY_BUTTON_DPAD_UP,
	"drink": JOY_BUTTON_DPAD_DOWN,
}


func _enter_tree() -> void:
	for action: String in KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var key_event := InputEventKey.new()
			key_event.physical_keycode = key
			InputMap.action_add_event(action, key_event)
		var button_event := InputEventJoypadButton.new()
		button_event.button_index = BUTTONS[action]
		InputMap.action_add_event(action, button_event)
