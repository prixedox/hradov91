class_name Cutscene
extends Control
## Story scenes: black bars slide in, the player's controls freeze, an optional fixed
## camera frames the shot, and lines play as subtitles with the speaker's name. Each
## line holds for a reading time; E skips to the next.

signal started
signal finished

const BAR_FRACTION := 0.12
const BAR_SLIDE_S := 0.4
## Reading time: a base plus a little per character, so short lines do not linger.
const LINE_BASE_S := 1.6
const LINE_PER_CHAR_S := 0.055
## Chapter titles and mission results stay up this long, over scenes and play alike.
const ANNOUNCE_S := 4.0
const HANDBACK_S := 0.2
## A soft fill light rides with fixed shots after dark, so faces read as they would on film.
const KEY_ENERGY := 2.5
const KEY_RANGE := 9.0

var _player: Player
var _seat: CarSeat
var _arsenal: Arsenal
var _game_camera: Camera3D
var _shot_camera := Camera3D.new()
var _key_light := OmniLight3D.new()
var _top := ColorRect.new()
var _bottom := ColorRect.new()
var _speaker := Label.new()
var _text := Label.new()
var _announce := Label.new()
var _announce_s := 0.0
var _lines: Array = []
var _line := -1
var _line_s := 0.0
var _playing := false


func _init() -> void:
	name = "Cutscene"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for bar: ColorRect in [_top, _bottom]:
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
	for label: Label in [_speaker, _text]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_speaker.add_theme_font_size_override("font_size", 22)
	_text.add_theme_font_size_override("font_size", 26)
	_announce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_announce.add_theme_font_size_override("font_size", 40)
	_announce.add_theme_color_override("font_color", Color("f2e6b8"))
	_announce.add_theme_color_override("font_outline_color", Color.BLACK)
	_announce.add_theme_constant_override("outline_size", 10)
	_announce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_announce.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 160)
	_announce.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(_announce)
	_shot_camera.name = "ShotCamera"
	add_child(_shot_camera)
	_key_light.name = "KeyLight"
	_key_light.light_color = Color("ffe2c0")
	_key_light.omni_range = KEY_RANGE
	_key_light.shadow_enabled = false
	_key_light.visible = false
	_shot_camera.add_child(_key_light)
	_key_light.position = Vector3(0.8, 0.6, 0)


func setup(player: Player, seat: CarSeat, arsenal: Arsenal, game_camera: Camera3D) -> void:
	_player = player
	_seat = seat
	_arsenal = arsenal
	_game_camera = game_camera


## A big centred title ("POSLEDNÍ SMĚNA", "MISE SPLNĚNA") for a few seconds.
func announce(text: String) -> void:
	_announce.text = text
	_announce_s = ANNOUNCE_S
	_announce.visible = true
	visible = true


func announcement() -> String:
	return _announce.text if _announce_s > 0.0 else ""


func is_playing() -> bool:
	return _playing


## Plays `lines` ([speaker id, text] pairs). `shot` is {from: Vector3, at: Vector3} for a
## fixed camera, or empty to keep the game camera on the player.
func play(lines: Array, shot: Dictionary = {}) -> void:
	_lines = lines
	_line = -1
	_playing = true
	visible = true
	_freeze(true)
	if shot.has("from"):
		_shot_camera.global_position = shot.from
		_shot_camera.look_at(shot.at)
		_shot_camera.make_current()
		_key_light.visible = true
	started.emit()
	_layout_bars(0.0)
	create_tween().tween_method(_layout_bars, 0.0, 1.0, BAR_SLIDE_S)
	_next_line()


## The line on screen as [speaker id, text], or [] between scenes.
func current_line() -> Array:
	return _lines[_line] if _playing and _line >= 0 and _line < _lines.size() else []


func _process(delta: float) -> void:
	if _announce_s > 0.0:
		_announce_s -= delta
		if _announce_s <= 0.0:
			_announce.visible = false
			visible = _playing
	if not _playing:
		return
	# Follows the night as it changes; a mission may set the clock in the same tick.
	_key_light.light_energy = KEY_ENERGY * NightLights.level()
	_line_s -= delta
	if _line_s <= 0.0 or Input.is_action_just_pressed("use"):
		_next_line()


func _next_line() -> void:
	_line += 1
	if _line >= _lines.size():
		_end()
		return
	# The first line arrives with the bars; each one after it with a soft tick.
	if _line > 0:
		Sfx.ui(&"click")
	var speaker: StringName = _lines[_line][0]
	var text: String = _lines[_line][1]
	_speaker.text = Cast.speaker_name(speaker)
	_speaker.add_theme_color_override("font_color", Cast.speaker_color(speaker))
	_text.text = text
	_line_s = LINE_BASE_S + LINE_PER_CHAR_S * text.length()


func _end() -> void:
	_playing = false
	_top.size = Vector2.ZERO
	_bottom.size = Vector2.ZERO
	_speaker.text = ""
	_text.text = ""
	visible = _announce_s > 0.0
	_lines = []
	_key_light.visible = false
	if _game_camera:
		_game_camera.make_current()
	_freeze(false)
	finished.emit()


func _freeze(on: bool) -> void:
	_player.set_input_enabled(not on)
	if _arsenal:
		_arsenal.set_enabled(not on)
	if _seat:
		# The seat reads the pedals every tick; stopped, the car would keep its last input.
		if on and _seat.car:
			_seat.car.set_controls(0, 0, 0, true)
		if on:
			_seat.set_physics_process(false)
		else:
			# The E that skipped the last line must not also get Pavel in or out of a car.
			get_tree().create_timer(HANDBACK_S, true, true).timeout.connect(_hand_back_seat)


## A scene that started meanwhile keeps the seat; it hands it back when it ends.
func _hand_back_seat() -> void:
	if not _playing:
		_seat.set_physics_process(true)


func _layout_bars(t: float) -> void:
	var view := get_viewport_rect().size
	var h := view.y * BAR_FRACTION * t
	_top.position = Vector2.ZERO
	_top.size = Vector2(view.x, h)
	_bottom.position = Vector2(0, view.y - h)
	_bottom.size = Vector2(view.x, h)
	# Room for two lines of subtitle above the bar; one line sits at the bottom of the box.
	_speaker.position = Vector2(view.x * 0.15, view.y - h - 112)
	_speaker.size = Vector2(view.x * 0.7, 28)
	_text.position = Vector2(view.x * 0.15, view.y - h - 84)
	_text.size = Vector2(view.x * 0.7, 76)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
