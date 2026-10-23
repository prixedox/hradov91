class_name PauseMenu
extends Control
## Esc toggles; losing window focus opens it. Pausing the tree stops the player
## and frees the mouse.


var _settings: Settings
var _settings_path := ""
var _camera: FollowCamera
var _slider := HSlider.new()


func _init() -> void:
	name = "PauseMenu"
	_slider.min_value = Settings.MIN_SENSITIVITY
	_slider.max_value = Settings.MAX_SENSITIVITY
	_slider.step = 0.05
	_slider.custom_minimum_size = Vector2(300, 24)
	_slider.value_changed.connect(_on_sensitivity)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(300, 0)
	box.position += Vector2(-150, -60)
	add_child(box)
	var title := Label.new()
	title.text = "HRADOV '91"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var label := Label.new()
	label.text = "Citlivost myši"
	box.add_child(label)
	box.add_child(_slider)
	for entry: Array in [["Resume", close], ["Quit", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = entry[0]
		b.pressed.connect(entry[1])
		box.add_child(b)


## Hooks the sensitivity slider up to the camera and the settings file.
func setup(settings: Settings, settings_path: String, camera: FollowCamera) -> void:
	_settings = settings
	_settings_path = settings_path
	_camera = camera
	_slider.value = settings.mouse_sensitivity


func sensitivity_slider() -> HSlider:
	return _slider


func _on_sensitivity(value: float) -> void:
	if _settings:
		_settings.mouse_sensitivity = value
		_camera.sensitivity = _settings.mouse_sensitivity


func is_open() -> bool:
	return visible


func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _settings:
		var err := _settings.save(_settings_path)
		if err != OK:
			push_error("PauseMenu: could not save settings to %s: %s" % [_settings_path, error_string(err)])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not visible:
		open()
