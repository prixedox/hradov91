extends Node
## Registers input actions in code so all bindings live in one readable
## place instead of serialized InputEvent blobs in project.godot.

const KEY_ACTIONS := {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"sprint": KEY_SHIFT,
	"walk": KEY_ALT,
	"jump": KEY_SPACE,
	"use": KEY_E,
	"handbrake": KEY_SPACE,
	"pause": KEY_ESCAPE,
	"screenshot": KEY_F12,
}


func _enter_tree() -> void:
	for action: String in KEY_ACTIONS:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_ACTIONS[action]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_add_event(action, event)
