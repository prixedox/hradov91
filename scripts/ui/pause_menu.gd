class_name PauseMenu
extends Control
## Esc toggles; losing window focus opens it. Pausing the tree stops the player
## and frees the mouse. Sliders set mouse sensitivity, the master volume and the music;
## a toggle switches fullscreen and a list picks the graphics quality.


var _settings: Settings
var _settings_path := ""
var _camera: FollowCamera
var _slider := HSlider.new()
var _volume := HSlider.new()
var _music := HSlider.new()
var _fullscreen := CheckButton.new()
var _quality := OptionButton.new()
var _apply_quality: Callable


func _init() -> void:
	name = "PauseMenu"
	_slider.min_value = Settings.MIN_SENSITIVITY
	_slider.max_value = Settings.MAX_SENSITIVITY
	_slider.step = 0.05
	_slider.custom_minimum_size = Vector2(300, 24)
	_slider.value_changed.connect(_on_sensitivity)
	for s: HSlider in [_volume, _music]:
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(300, 24)
	_volume.value_changed.connect(_on_volume)
	_music.value_changed.connect(_on_music)
	_fullscreen.text = "Celá obrazovka"
	_fullscreen.toggled.connect(_on_fullscreen)
	for q: String in ["Nízká", "Střední", "Vysoká"]:
		_quality.add_item(q)
	_quality.item_selected.connect(_on_quality)
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(300, 0)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(box)
	var title := Label.new()
	title.text = "HRADOV '91"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color("f2e6b8"))
	box.add_child(title)
	var label := Label.new()
	label.text = "Citlivost myši"
	box.add_child(label)
	box.add_child(_slider)
	var volume_label := Label.new()
	volume_label.text = "Hlasitost"
	box.add_child(volume_label)
	box.add_child(_volume)
	var music_label := Label.new()
	music_label.text = "Hudba"
	box.add_child(music_label)
	box.add_child(_music)
	box.add_child(_fullscreen)
	var quality_label := Label.new()
	quality_label.text = "Kvalita obrazu"
	box.add_child(quality_label)
	box.add_child(_quality)
	for entry: Array in [["Pokračovat", close], ["Konec", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = entry[0]
		b.pressed.connect(entry[1])
		box.add_child(b)


## Hooks the sliders up to the camera, the mixer and the settings file. `apply_quality` takes a
## Settings.Quality and sets the renderer to it.
func setup(settings: Settings, settings_path: String, camera: FollowCamera, apply_quality: Callable) -> void:
	_settings = settings
	_settings_path = settings_path
	_camera = camera
	_slider.value = settings.mouse_sensitivity
	_volume.value = settings.master_volume
	_music.value = settings.music_volume
	_fullscreen.set_pressed_no_signal(settings.fullscreen)
	_apply_quality = apply_quality
	_quality.select(settings.quality)


func sensitivity_slider() -> HSlider:
	return _slider


func volume_slider() -> HSlider:
	return _volume


func music_slider() -> HSlider:
	return _music


func fullscreen_toggle() -> CheckButton:
	return _fullscreen


func quality_list() -> OptionButton:
	return _quality


## The window mode for the setting; the headless test runner has no window to change.
static func apply_fullscreen(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _on_fullscreen(on: bool) -> void:
	if _settings:
		_settings.fullscreen = on
		apply_fullscreen(on)


func _on_quality(index: int) -> void:
	if _settings:
		_settings.quality = index as Settings.Quality
		_apply_quality.call(_settings.quality)


func _on_volume(value: float) -> void:
	if _settings:
		_settings.master_volume = value
		AudioBuses.set_master_volume(_settings.master_volume)


func _on_music(value: float) -> void:
	if _settings:
		_settings.music_volume = value
		AudioBuses.set_music_volume(_settings.music_volume)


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
