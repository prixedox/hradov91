class_name Settings
extends RefCounted
## Player preferences, kept in a ConfigFile apart from the save game.

const MIN_SENSITIVITY := 0.2
const MAX_SENSITIVITY := 3.0

var mouse_sensitivity := 1.0:
	set(v):
		mouse_sensitivity = clampf(v, MIN_SENSITIVITY, MAX_SENSITIVITY)


func load(path: String) -> Error:
	var cfg := ConfigFile.new()
	var err := cfg.load(path)
	if err != OK:
		return err
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", 1.0))
	return OK


func save(path: String) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	return cfg.save(path)
